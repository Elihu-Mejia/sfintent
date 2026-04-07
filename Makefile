# Project settings
TARGET = sfintent.so
SRC = sfintent.c

# Compiler and flags
CC = gcc
CFLAGS = -O2 -Wall -fPIC $(shell pkg-config --cflags fluidsynth lua)
LDFLAGS = -shared -undefined dynamic_lookup $(shell pkg-config --libs fluidsynth lua)

# Default target
all: $(TARGET)

# Build the shared library
$(TARGET): $(SRC)
	$(CC) $(CFLAGS) -o $@ $^ $(LDFLAGS)

# Clean build artifacts
clean:
	rm -f $(TARGET)

# Helpful for testing
test: $(TARGET)
	lua -e 'local sf = require("sfintent"); print("Module loaded successfully: ", sf.init())'

.PHONY: all clean test