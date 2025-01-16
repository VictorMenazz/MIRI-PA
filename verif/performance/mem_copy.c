#include <stdint.h>
#include <stdio.h>

void main() {
    printf("Starting test program...\n");

    int a[128], b[128];
    int i;

    for (i = 0; i < 128; i++) {
        a[i] = 5;
    }

    for (i = 0; i < 128; i++) {
        b[i] = a[i];
    }

    printf("First element of array b: %d\n", b[0]);

    // Finish test program
    while (1);
}
