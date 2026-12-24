#pragma once
#include <cuda_runtime.h>
#include <stdexcept>
#include <string>

#define CUDA_CHECK(call)                                                   \
    do {                                                                   \
        cudaError_t err_ = (call);                                         \
        if (err_ != cudaSuccess)                                           \
            throw std::runtime_error(std::string(cudaGetErrorString(err_)) \
                + " at " + __FILE__ + ":" + std::to_string(__LINE__));     \
    } while (0)
