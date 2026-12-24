#include "device_buffer.h"
#include <iostream>

int main() {
    DeviceBuffer<float> a(4);
    a.copy_from({1, 2, 3, 4});

    DeviceBuffer<float> b = std::move(a);
    std::cout << "a is empty: " << (a.data() == nullptr) << "\n";
    for (float x : b.to_host()) std::cout << x << " ";
    std::cout << "\n";

    // 1000 buffers of 256 MB: far more than the GPU has, unless each one is freed
    for (int i = 0; i < 1000; i++)
        DeviceBuffer<float> big(64 * 1024 * 1024);
    std::cout << "no leak\n";
}
