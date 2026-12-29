#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

bool lookupCity(const char *path, const char *ip, char *label, size_t capacity,
                double *latitude, double *longitude);

bool lookupNetwork(const char *path, const char *ip, char *name, size_t capacity, uint32_t *number);
