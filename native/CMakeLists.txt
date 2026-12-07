cmake_minimum_required(VERSION 3.22.1)
project(docsuite_native LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# Third-party pre-compiled arm64-v8a libraries root (override via -DDOCSUITE_THIRD_PARTY_DIR=...)
if(NOT DEFINED DOCSUITE_THIRD_PARTY_DIR)
  set(DOCSUITE_THIRD_PARTY_DIR "$ENV{HOME}/.dev_vol/third_party")
endif()

add_library(docsuite_native SHARED
  docsuite_native.cpp
)

target_include_directories(docsuite_native PUBLIC
  ${CMAKE_CURRENT_SOURCE_DIR}
)

# Link stripped OpenCV 4.11.0 (core, imgproc, imgcodecs only — ZERO OCR / ML)
set(OPENCV_DIR "${DOCSUITE_THIRD_PARTY_DIR}/opencv_android_arm64")
if(EXISTS "${OPENCV_DIR}/sdk/native/jni/include")
  target_compile_definitions(docsuite_native PRIVATE DOCSUITE_HAS_OPENCV=1)
  target_include_directories(docsuite_native PRIVATE "${OPENCV_DIR}/sdk/native/jni/include")
  foreach(_cv_lib opencv_imgcodecs opencv_imgproc opencv_core)
    if(EXISTS "${OPENCV_DIR}/sdk/native/staticlibs/arm64-v8a/lib${_cv_lib}.a")
      target_link_libraries(docsuite_native PRIVATE "${OPENCV_DIR}/sdk/native/staticlibs/arm64-v8a/lib${_cv_lib}.a")
    elseif(EXISTS "${OPENCV_DIR}/sdk/native/libs/arm64-v8a/lib${_cv_lib}.so")
      target_link_libraries(docsuite_native PRIVATE "${OPENCV_DIR}/sdk/native/libs/arm64-v8a/lib${_cv_lib}.so")
    endif()
  endforeach()
endif()

# Link pre-compiled ZXing-cpp for QR / Barcode decoding
set(ZXING_DIR "${DOCSUITE_THIRD_PARTY_DIR}/zxing_android_arm64")
if(EXISTS "${ZXING_DIR}/include")
  target_compile_definitions(docsuite_native PRIVATE DOCSUITE_HAS_ZXING=1)
  target_include_directories(docsuite_native PRIVATE "${ZXING_DIR}/include")
  if(EXISTS "${ZXING_DIR}/lib/libZXing.a")
    target_link_libraries(docsuite_native PRIVATE "${ZXING_DIR}/lib/libZXing.a")
  endif()
endif()

# Strip symbols and enable GC sections to stay under <28 MB total binary ceiling
target_compile_options(docsuite_native PRIVATE
  -O3
  -fvisibility=hidden
  -ffunction-sections
  -fdata-sections
)

if(ANDROID)
  target_link_options(docsuite_native PRIVATE -Wl,--gc-sections -Wl,--strip-all)
  find_library(log-lib log)
  target_link_libraries(docsuite_native PRIVATE ${log-lib} z)
endif()
