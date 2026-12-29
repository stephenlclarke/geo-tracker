#include "CityDB.h"
#include <maxminddb.h>
#include <stdio.h>

bool lookupCity(const char *path, const char *ip, char *label, size_t capacity,
                double *latitude, double *longitude) {
    MMDB_s database;
    if (MMDB_open(path, MMDB_MODE_MMAP, &database) != MMDB_SUCCESS) return false;
    int gai = 0;
    int error = 0;
    MMDB_lookup_result_s result = MMDB_lookup_string(&database, ip, &gai, &error);
    MMDB_entry_s entry = result.entry;
    MMDB_entry_data_s country = {0};
    MMDB_entry_data_s city = {0};
    MMDB_entry_data_s lat = {0};
    MMDB_entry_data_s lon = {0};
    bool valid = !gai && !error && result.found_entry &&
        !MMDB_get_value(&entry, &country, "country", "iso_code", NULL) &&
        country.type == MMDB_DATA_TYPE_UTF8_STRING && country.data_size == 2 &&
        !MMDB_get_value(&entry, &lat, "location", "latitude", NULL) &&
        !MMDB_get_value(&entry, &lon, "location", "longitude", NULL) &&
        lat.type == MMDB_DATA_TYPE_DOUBLE && lon.type == MMDB_DATA_TYPE_DOUBLE;
    if (valid) {
        bool named = !MMDB_get_value(&entry, &city, "city", "names", "en", NULL) &&
            city.type == MMDB_DATA_TYPE_UTF8_STRING && city.data_size < capacity;
        snprintf(label, capacity, "%.*s%s%.2s", named ? (int)city.data_size : 0,
                 named ? city.utf8_string : "", named ? ", " : "", country.utf8_string);
        *latitude = lat.double_value;
        *longitude = lon.double_value;
    }
    MMDB_close(&database);
    return valid;
}

bool lookupNetwork(const char *path, const char *ip, char *name, size_t capacity, uint32_t *number) {
    MMDB_s database;
    if (MMDB_open(path, MMDB_MODE_MMAP, &database) != MMDB_SUCCESS) return false;
    int gai = 0;
    int error = 0;
    MMDB_lookup_result_s result = MMDB_lookup_string(&database, ip, &gai, &error);
    MMDB_entry_data_s org = {0};
    MMDB_entry_data_s asn = {0};
    bool valid = !gai && !error && result.found_entry &&
        !MMDB_get_value(&result.entry, &org, "autonomous_system_organization", NULL) &&
        org.type == MMDB_DATA_TYPE_UTF8_STRING && org.data_size > 0 && org.data_size < capacity &&
        !MMDB_get_value(&result.entry, &asn, "autonomous_system_number", NULL) &&
        asn.type == MMDB_DATA_TYPE_UINT32 && asn.uint32 > 0;
    if (valid) {
        snprintf(name, capacity, "%.*s", (int)org.data_size, org.utf8_string);
        *number = asn.uint32;
    }
    MMDB_close(&database);
    return valid;
}
