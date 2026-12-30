#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
void Threads_count_(uint64_t), Threads_move_(uint64_t);
uint64_t Threads_torn_(uint64_t), Threads_counted(void), Threads_moved(void);
enum { N = 200000, MANY = 4 };
static uint64_t torn[MANY];
static void *work(void *which) { Threads_count_(N); Threads_move_(N); torn[(intptr_t)which] = Threads_torn_(N); return 0; }
int main(void) {
  pthread_t t[MANY];
  for (intptr_t i = 0; i < MANY; i++) pthread_create(&t[i], 0, work, (void *)i);
  for (int i = 0; i < MANY; i++) pthread_join(t[i], 0);
  uint64_t seen = 0; for (int i = 0; i < MANY; i++) seen += torn[i];
  printf("%llu %llu %llu\n", (unsigned long long)Threads_counted(), (unsigned long long)Threads_moved(), (unsigned long long)seen);
}
