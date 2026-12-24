#include "cuda_check.h"
#include "device_buffer.h"
#include <algorithm>
#include <cmath>
#include <iostream>
#include <random>
#include <vector>

__global__ void add_kernel(float* c, const float* a, const float* b, int64_t n) {
    int64_t start = (int64_t)blockIdx.x * blockDim.x + threadIdx.x;
    int64_t step  = (int64_t)gridDim.x * blockDim.x;
    for (int64_t i = start; i < n; i += step)
        c[i] = a[i] + b[i];
}

__global__ void saxpy_kernel(float alpha, const float* x, float* y, int64_t n) {
    int64_t start = (int64_t)blockIdx.x * blockDim.x + threadIdx.x;
    int64_t step  = (int64_t)gridDim.x * blockDim.x;
    for (int64_t i = start; i < n; i += step)
        y[i] = alpha * x[i] + y[i];
}

struct View {
    const float* data;
    int64_t rows, cols, row_stride, col_stride, offset;
};

__device__ float at(View t, int64_t i, int64_t j) {
    return t.data[t.offset + i * t.row_stride + j * t.col_stride];
}

__global__ void add2d_kernel(float* out, View a, View b) {
    int64_t n = a.rows * a.cols;
    int64_t start = (int64_t)blockIdx.x * blockDim.x + threadIdx.x;
    int64_t step  = (int64_t)gridDim.x * blockDim.x;
    for (int64_t k = start; k < n; k += step) {
        int64_t i = k / a.cols;
        int64_t j = k % a.cols;
        out[k] = at(a, i, j) + at(b, i, j);
    }
}

// enough blocks for one element per thread, but at most 1024; the loop does the rest
static int blocks_for(int64_t n) {
    return (int)std::min<int64_t>((n + 255) / 256, 1024);
}

static bool matches(const std::vector<float>& ours, const std::vector<float>& ref) {
    if (ours.size() != ref.size()) return false;
    for (size_t k = 0; k < ref.size(); k++)
        if (std::fabs(ours[k] - ref[k]) > 1e-6f + 1e-5f * std::fabs(ref[k])) return false;
    return true;
}

int main() {
    std::mt19937 rng(0);
    std::normal_distribution<float> dist;
    auto make_random = [&](int64_t n) {
        std::vector<float> v(n);
        for (float& x : v) x = dist(rng);
        return v;
    };

    // 1. vector add; n is not a multiple of 256
    int64_t n = 1000003;
    std::vector<float> a = make_random(n), b = make_random(n);
    DeviceBuffer<float> da(n), db(n), dc(n);
    da.copy_from(a);
    db.copy_from(b);
    add_kernel<<<blocks_for(n), 256>>>(dc.data(), da.data(), db.data(), n);
    CUDA_CHECK(cudaGetLastError());
    std::vector<float> ref(n);
    for (int64_t k = 0; k < n; k++) ref[k] = a[k] + b[k];
    std::cout << "add   " << (matches(dc.to_host(), ref) ? "ok" : "FAILED") << "\n";

    // 2. saxpy: y = 2.5 * x + y, written back into db
    float alpha = 2.5f;
    saxpy_kernel<<<blocks_for(n), 256>>>(alpha, da.data(), db.data(), n);
    CUDA_CHECK(cudaGetLastError());
    for (int64_t k = 0; k < n; k++) ref[k] = alpha * a[k] + b[k];
    std::cout << "saxpy " << (matches(db.to_host(), ref) ? "ok" : "FAILED") << "\n";

    
    int64_t R = 300, C = 500;
    std::vector<float> ha = make_random(R * C), hb = make_random(C * R);
    DeviceBuffer<float> ga(R * C), gb(C * R), gout(C * R);
    ga.copy_from(ha);
    gb.copy_from(hb);
    View a_t{ga.data(), C, R, 1, C, 0};   // transposed: strides swapped
    View b_v{gb.data(), C, R, R, 1, 0};   // plain row-major
    add2d_kernel<<<blocks_for(C * R), 256>>>(gout.data(), a_t, b_v);
    CUDA_CHECK(cudaGetLastError());
    std::vector<float> ref2(C * R);
    for (int64_t i = 0; i < C; i++)
        for (int64_t j = 0; j < R; j++)
            ref2[i * R + j] = ha[j * C + i] + hb[i * R + j];
    std::cout << "add2d " << (matches(gout.to_host(), ref2) ? "ok" : "FAILED") << "\n";
}
