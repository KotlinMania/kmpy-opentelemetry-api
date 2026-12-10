package io.github.kotlinmania.opentelemetryapi

import io.github.kotlinmania.kmpy.lang.pyUse
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

class PyOtelTest {
    @Test
    fun noopTracerAndSpanOperateCleanly() {
        val tracer = PyOtelTrace.getTracer("test.module", "1.0.0")
        var entered = false
        tracer.startAsCurrentSpan("op", attributes = mapOf("k" to "v"), kind = PyOtelSpanKind.CLIENT).pyUse { span ->
            entered = true
            span.setAttribute("http.status_code", 200)
            span.setStatus(PyOtelStatus(PyOtelStatusCode.OK))
            span.recordException(IllegalStateException("ignored"))
        }
        assertTrue(entered)
    }

    @Test
    fun inMemoryMetricsRecordCountersAndHistograms() {
        val reader = PyOtelInMemoryMetricReader()
        val provider = PyOtelInMemoryMeterProvider(listOf(reader))
        assertFalse(provider.isShutdown())

        PyOtelMetrics.withMeterProvider(provider) {
            val meter = PyOtelMetrics.getMeter("teams.api", "2.2.1")
            val counter = meter.createCounter("outbound.calls")
            counter.add(1, mapOf("method" to "POST"))
            counter.add(2L, mapOf("method" to "POST"))
            counter.add(1, mapOf("method" to "GET"))

            val histogram = meter.createHistogram("handler.duration", unit = "ms")
            histogram.record(10.0, mapOf("route" to "message"))
            histogram.record(30L, mapOf("route" to "message"))
            histogram.record(20, mapOf("route" to "message"))
        }

        val data = assertNotNull(reader.getMetricsData())
        assertEquals(1, data.resourceMetrics.size)
        val scopes = data.resourceMetrics.first().scopeMetrics
        assertEquals(1, scopes.size)
        val scope = scopes.first()
        assertEquals("teams.api", scope.scopeName)
        assertEquals("2.2.1", scope.scopeVersion)

        val counterMetric = scope.metrics.first { it.name == "outbound.calls" }
        assertEquals(2, counterMetric.dataPoints.size)
        assertEquals(3L, counterMetric.dataPoints.first { it.attributes["method"] == "POST" }.value)
        assertEquals(1L, counterMetric.dataPoints.first { it.attributes["method"] == "GET" }.value)

        val histMetric = scope.metrics.first { it.name == "handler.duration" }
        assertEquals(1, histMetric.histogramDataPoints.size)
        val bucket = histMetric.histogramDataPoints.first()
        assertEquals(60.0, bucket.sum)
        assertEquals(3L, bucket.count)
        assertEquals(10.0, bucket.min)
        assertEquals(30.0, bucket.max)

        provider.shutdown()
        assertTrue(provider.isShutdown())
    }
}
