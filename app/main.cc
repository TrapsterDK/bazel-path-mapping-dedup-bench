#include <iostream>

#include "app/greeting.pb.h"

int main() {
  repro::Greeting greeting;
  greeting.set_text("hello");
  std::cout << greeting.DebugString();
  return 0;
}
