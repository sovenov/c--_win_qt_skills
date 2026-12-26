sample(acceleration Gui)
target_link_libraries(acceleration PRIVATE d3d11)
add_test(NAME forced_raster COMMAND acceleration --software)
add_test(NAME warp_or_raster COMMAND acceleration --warp)
