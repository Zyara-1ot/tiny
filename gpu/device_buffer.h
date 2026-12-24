#pragma once
#include "cuda_check.h"
#include <cuda_runtime.h>
#include <cstdint>
#include <stdexcept>
#include <utility>
#include <vector>

template <typename T>
class DeviceBuffer {
public:
    
    explicit DeviceBuffer(int64_t n) : n_(n) {
        CUDA_CHECK(cudaMalloc((void**)&ptr_, n * sizeof(T)));
    }

    
    ~DeviceBuffer() { cudaFree(ptr_); }

   
    DeviceBuffer(const DeviceBuffer&) = delete;
    DeviceBuffer& operator=(const DeviceBuffer&) = delete;

   
    DeviceBuffer(DeviceBuffer&& other) noexcept
        : ptr_(std::exchange(other.ptr_, nullptr)),
          n_(std::exchange(other.n_, 0)) {}

    
    DeviceBuffer& operator=(DeviceBuffer&& other) noexcept {
        std::swap(ptr_, other.ptr_);
        std::swap(n_, other.n_);
        return *this;
    }

    void copy_from(const std::vector<T>& v) {
        if ((int64_t)v.size() != n_)
            throw std::runtime_error("sizes do not match");
        CUDA_CHECK(cudaMemcpy(ptr_, v.data(), n_ * sizeof(T), cudaMemcpyHostToDevice));
    }

    std::vector<T> to_host() const {
        std::vector<T> v(n_);
        CUDA_CHECK(cudaMemcpy(v.data(), ptr_, n_ * sizeof(T), cudaMemcpyDeviceToHost));
        return v;
    }

    T* data() const { return ptr_; }
    int64_t size() const { return n_; }

private:
    T* ptr_ = nullptr;
    int64_t n_ = 0;
};
