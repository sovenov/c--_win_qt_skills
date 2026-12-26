#include "kit.h"
#include <QCoreApplication>
#include <QElapsedTimer>
#include <QTextStream>
#include <intrin.h>
#include <array>
#include <vector>
#include <cstdint>
#include <numeric>
#include <algorithm>

using Sum = uint64_t (*)(const unsigned char*, size_t);
uint64_t avxSum(const unsigned char*, size_t);

static uint64_t reference(const unsigned char *data, size_t size) {
    return std::accumulate(data, data+size, uint64_t{0});
}
static uint64_t sseSum(const unsigned char *data, size_t size) {
    auto total = _mm_setzero_si128();
    while (size >= 16) {
        const auto x = _mm_loadu_si128(reinterpret_cast<const __m128i*>(data));
        total = _mm_add_epi64(total, _mm_sad_epu8(x,_mm_setzero_si128()));
        data += 16;
        size -= 16;
    }
    alignas(16) std::array<uint64_t,2> lanes{};
    _mm_store_si128(reinterpret_cast<__m128i*>(lanes.data()),total);
    return lanes[0]+lanes[1]+reference(data,size);
}
struct Capabilities { bool sse2=false, avx2=false; };
static Capabilities detect() {
    int regs[4]{};
    __cpuid(regs,0);
    const int last=regs[0];
    Capabilities caps;
    if (last<1) return caps;
    __cpuidex(regs,1,0);
    caps.sse2=(regs[3]&(1<<26))!=0;
    constexpr int need=(1<<27)|(1<<28)|(1<<12); // OSXSAVE, AVX and FMA
    if (last<7 || (regs[2]&need)!=need || (_xgetbv(0)&6)!=6) return caps;
    __cpuidex(regs,7,0);
    constexpr int features=(1<<5)|(1<<3)|(1<<8); // AVX2 plus BMI1/BMI2 for MSVC
    caps.avx2=(regs[1]&features)==features;
    return caps;
}

int main(int argc,char **argv) {
    if (!kitMatches()) return 10;
    QCoreApplication app(argc,argv);
    const auto args=app.arguments();
    const auto caps=detect();
    QTextStream out(stdout);
    out << "SSE2=" << caps.sse2 << " AVX2 path=" << caps.avx2 << '\n';
    std::vector<std::pair<const char*,Sum>> paths{{"reference",reference}};
    if (!args.contains("--baseline")) {
        if (caps.sse2) paths.push_back({"sse2",sseSum});
        if (caps.avx2) paths.push_back({"avx2",avxSum});
    }
    std::vector<unsigned char> data(4*1024*1024+45);
    for (size_t i=0; i<data.size(); ++i) data[i]=static_cast<unsigned char>((i*37+i/71)%256);
    const auto expected=reference(data.data()+1,data.size()-1);
    for (auto [name,sum]:paths) {
        for (size_t off=0; off<33; ++off)
            for (size_t n=0; n<100; ++n)
                if (sum(data.data()+off,n)!=reference(data.data()+off,n)) return 2;
        std::array<qint64,9> ns{};
        for (auto &elapsed:ns) {
            QElapsedTimer timer;
            timer.start();
            const auto value=sum(data.data()+1,data.size()-1);
            elapsed=timer.nsecsElapsed();
            if (value!=expected) return 3;
        }
        std::sort(ns.begin(),ns.end());
        out << name << " median_ns=" << ns[4] << " sum=" << qulonglong(expected) << '\n';
    }
    out << "Selected: " << paths.back().first << '\n';
}
