#include <upcxx/upcxx.hpp>
#include <iostream>

int main()
{
    upcxx::init();

    std::cout << "Hello from rank "
              << upcxx::rank_me()
              << " of "
              << upcxx::rank_n()
              << std::endl;

    upcxx::barrier();
    upcxx::finalize();
    return 0;
}
