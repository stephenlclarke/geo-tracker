#pragma once
#include <stdbool.h>
#include <stddef.h>

bool lookupCity(const char *path, const char *ip, char *label, size_t capacity,
                double *latitude, double *longitude);

#include <stdint.h>
bool lookupNetwork(const char *path, const char *ip, char *name, size_t capacity, uint32_t *number);
