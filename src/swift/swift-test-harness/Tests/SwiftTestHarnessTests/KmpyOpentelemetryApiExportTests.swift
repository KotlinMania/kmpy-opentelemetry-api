import KmpyOpentelemetryApi
#if canImport(Testing)
import Testing

@Suite("KmpyOpentelemetryApi Swift Export Tests")
struct KmpyOpentelemetryApiExportTests {
    @Test("Noop tracer and in-memory metrics work via Swift Export")
    func testNoopTracerAndInMemoryMetrics() {
        let tracer = PyOtelTrace.shared.getTracer(
            instrumentingModuleName: "swift.test",
            instrumentingLibraryVersion: "1.0.0"
        )
        let ctx = tracer.startAsCurrentSpan(
            name: "swift.span",
            attributes: nil,
            kind: .CLIENT,
            recordException: true,
            setStatusOnException: true
        )
        let entered = ctx.enter()
        #expect(entered != nil)
        if let span = entered as? any PyOtelSpan {
            span.setStatus(status: PyOtelStatus(statusCode: .OK, description: nil))
        }
        ctx.exit()

        let reader = PyOtelInMemoryMetricReader()
        let provider = PyOtelInMemoryMeterProvider(metricReaders: [reader])
        let meter = provider.getMeter(name: "swift.meter", version: "1.0.0")
        let counter = meter.createCounter(name: "requests", unit: "", description: "")
        counter.add(amount: Int64(2), attributes: nil)
        let data = reader.getMetricsData()
        #expect(data != nil)
        provider.shutdown()
        #expect(provider.isShutdown())
    }
}
#elseif canImport(XCTest)
import XCTest

final class KmpyOpentelemetryApiExportTests: XCTestCase {
    func testNoopTracerAndInMemoryMetrics() {
        let tracer = PyOtelTrace.shared.getTracer(
            instrumentingModuleName: "swift.test",
            instrumentingLibraryVersion: "1.0.0"
        )
        let ctx = tracer.startAsCurrentSpan(
            name: "swift.span",
            attributes: nil,
            kind: .CLIENT,
            recordException: true,
            setStatusOnException: true
        )
        let entered = ctx.enter()
        XCTAssertNotNil(entered)
        if let span = entered as? any PyOtelSpan {
            span.setStatus(status: PyOtelStatus(statusCode: .OK, description: nil))
        }
        ctx.exit()

        let reader = PyOtelInMemoryMetricReader()
        let provider = PyOtelInMemoryMeterProvider(metricReaders: [reader])
        let meter = provider.getMeter(name: "swift.meter", version: "1.0.0")
        let counter = meter.createCounter(name: "requests", unit: "", description: "")
        counter.add(amount: Int64(2), attributes: nil)
        let data = reader.getMetricsData()
        XCTAssertNotNil(data)
        provider.shutdown()
        XCTAssertTrue(provider.isShutdown())
    }
}
#endif
