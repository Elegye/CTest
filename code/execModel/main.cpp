#include <iostream>
#include <fstream>
#include <thread>
#include <chrono>

int main() {

    std::ifstream infile("Test.ini");
    if (!infile.is_open()) {
        std::cerr << "Failed to open Test.ini" << std::endl;
        return 1;
    }

    std::cout << "Test.ini content:" << std::endl;
    std::string line;
    while (std::getline(infile, line)) {
        std::cout << line << std::endl;
    }
    infile.close();

    std::this_thread::sleep_for(std::chrono::seconds(1));

    return 1;
}