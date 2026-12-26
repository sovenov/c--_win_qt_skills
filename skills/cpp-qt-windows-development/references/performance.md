# Performance decisions

Reproduce idle, cold start, warm throughput, scrolling p95 and cancel latency with a fixed dataset, size, power source and build. Run scripts/Measure-Performance.ps1 -ProcessId PID -Samples 10 -IntervalMs 500 on an owned process. CPU is percent of one logical processor. Compare private bytes, working set, USER/GDI counts and handles across equal cycles. Use ETW/WPA or VS CPU sampling to identify hot stacks. A wall-time speedup can hide higher energy or allocation cost.

Start with one worker on a two-core Athlon or a battery-sensitive laptop. Compare 1, 2 and a bounded pool on actual Intel Core, Xeon or Ryzen workloads. QThread::idealThreadCount can report -1. Leave UI headroom. Hardware concurrency does not predict P/E-core scheduling, memory bandwidth or virtual CPU quota. Avoid affinity pinning without evidence. On low RAM, stream reads, reuse buffers, pool small allocations only after profiling, cap queued bytes and cached images. Avoid busy timers and processEvents loops. Use asynchronous I/O or bounded synchronous work off the UI. Coalesce observer updates and stop idle wakeups.

For SIMD keep startup and libraries at baseline. MSVC x64 includes SSE2, modern x86 builds commonly assume SSE2 too. For older x86 explicitly define and test the required minimum. Use a scalar reference, SSE2 and selective SSE4.1 when beneficial. AVX needs CPUID AVX, OSXSAVE and XCR0 XMM/YMM state. AVX2 additionally needs leaf 7 and its feature bit. Validate other instructions emitted by /arch:AVX2 such as FMA or BMI. Keep that option file-local, avoid cross-unit optimization and audit the disassembly including dependencies. AVX-512 needs the used subsets plus state mask 0xE6 and a measured benefit. Never execute a forced unsupported path. Test offsets, tails, empty input, fallback and exact result equality before timing. [MSVC flags](https://learn.microsoft.com/en-us/cpp/build/reference/arch-x64).

| Workload | First choice | Recovery |
|---|---|---|
| Forms, text, modest charts | Qt raster QPainter with region invalidation, cached paths | Software is the baseline. Avoid rebuilding an entire image per event |
| Interactive textured scene | QOpenGLWidget after context/format validation, release resources with context current | Check context creation on Intel/AMD integrated, NVIDIA/AMD discrete, RDP and VM. Recreate once on context loss then use a raster widget |
| Windows geometry | Direct2D with D3D11 device for measured workload | Rebuild on D2DERR_RECREATE_TARGET, try WARP explicitly when useful |
| Computation and 3D | D3D11 feature-level check plus real draw/readback. D3D12 or Vulkan only for a demonstrated queue or resource need | Resolve optional runtime dynamically. Handle removed devices with a bounded retry, preserve CPU data, then WARP or CPU |

Measure transfers, GPU time, frame intervals, presentation and UI stalls separately. Software rasterization inside a driver is possible. Verify adapter identity before claiming hardware execution.
