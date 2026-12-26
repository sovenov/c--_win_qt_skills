sample(cpu)
target_sources(cpu PRIVATE "${folder}/avx.cpp")
set_source_files_properties("${folder}/avx.cpp" PROPERTIES COMPILE_OPTIONS "/arch:AVX2;/GL-")
add_test(NAME cpu_baseline COMMAND cpu --baseline)
