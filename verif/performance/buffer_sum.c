#include <stdint.h>
#include <stdio.h>

void buffer_sum() {
    //printf("Starting test program...\n");

    int a[128];
    int sum = 0;
    int i;

    for (i = 0; i < 128; i++) {
        sum += a[i];
    }

    //printf("Computation result: %d\n", sum);

    while (1);
}
