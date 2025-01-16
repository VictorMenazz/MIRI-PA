#include <stdint.h>
#include <stdio.h>

void main() {
    printf("Starting test program...\n");

    int a[128][128], b[128][128], c[128][128];
    int i, j, k;


    for (i = 0; i < 128; i++) {
        for (j = 0; j < 128; j++) {
            a[i][j] = 1;
            b[i][j] = 1;
            c[i][j] = 0;
        }
    }

    for (i = 0; i < 128; i++) {
        for (j = 0; j < 128; j++) {
            c[i][j] = 0;
            for (k = 0; k < 128; k++) {
                c[i][j] += a[i][k] * b[k][j];
            }
        }
    }

    // Print an element of matrix c as a simple check
    printf("c[0][0] = %d\n", c[0][0]);

    // Finish test program
    while (1);
}
