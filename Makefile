CC = gcc

# Detect OS
UNAME_S := $(shell uname -s)

# Common CFLAGS and LDFLAGS
CFLAGS := -O2 -Wall -fPIC $(shell pkg-config --cflags lua5.5 fluidsynth || pkg-config --cflags lua5.4 fluidsynth)
LDFLAGS := -shared $(shell pkg-config --libs fluidsynth)

# macOS specific adjustments
ifeq ($(UNAME_S),Darwin)
    LDFLAGS += -undefined dynamic_lookup
endif

TARGET = sfintent.so
SRC = sfintent.c

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(CFLAGS) -o $(TARGET) $(SRC) $(LDFLAGS)

clean:
	rm -f $(TARGET)

.PHONY: all clean