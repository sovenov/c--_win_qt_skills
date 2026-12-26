// The rest of the executable can run without AVX. No static initialization here.
#include <immintrin.h>
#include <array>
#include <cstdint>
#include <cstddef>

__declspec(noinline) uint64_t avxSum(const unsigned char *data, size_t size) {
    auto result=_mm256_setzero_si256();
    while (size>=32) {
        const auto x=_mm256_loadu_si256(reinterpret_cast<const __m256i*>(data));
        result=_mm256_add_epi64(result,_mm256_sad_epu8(x,_mm256_setzero_si256()));
        data+=32;
        size-=32;
    }
    alignas(32) std::array<uint64_t,4> lanes{};
    _mm256_store_si256(reinterpret_cast<__m256i*>(lanes.data()),result);
    auto total=lanes[0]+lanes[1]+lanes[2]+lanes[3];
    for (size_t i=0; i<size; ++i) total+=data[i];
    return total;
}
