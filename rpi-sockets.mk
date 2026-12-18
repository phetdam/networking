# rpi-sockets.mk
#
# RPI sockets tutorial build + test Makefile.
#
# Author: Derek Huang
# Copyright: MIT License
#
# This Makefile downloads the server.c and client.c files using wget, compiles
# + links them into socket and client executables, and then runs the client +
# server programs, connecting through localhost on port 54321.
#
# Usage:
#
# We first start with some basic usage that should be satisfactory for anyone
# invoking GNU Make directly in the top-level directory to process this file.
#
# To download .c files, compile + link, and run client/server test:
#
# $ make -f rpi-sockets.mk
#
# This is the same as building the defined test target:
#
# $ make -f rpi-sockets.mk test
#
# To download .c files, compile + link, but *not* run client/server test:
#
# $ make -f rpi-sockets.mk build
#
# To download .c files, compile + link, separately for client/server:
#
# $ make -f rpi-sockets.mk client
# $ make -f rpi-sockets.mk server
#
# To remove .c files and client/server programs:
#
# $ make -f rpi-sockets.mk clean
#
# For some more advanced usage, e.g. the way that the CMake build invokes Make
# to process this file, here is an example invocation where the client and
# server programs are compiled to have the more informative and less generic
# names rpi-sample-client and rpi-sample-server respectively:
#
# $ make -C build -f ../rpi-sockets.mk \
#     CLIENT=rpi-sample-client \
#     SERVER=rpi-sample-server
#
# Also note that the -C option is used so that Make is run in the given build
# directory to avoid leaving build artifacts in the top-level directory. The
# client + server .c files will also be saved to $(CLIENT).c and $(SERVER).c in
# order to match the new names of the client + server programs.
#

# compiler + flags if not explicitly specified
CC = gcc
# note: the C code is pretty messy so we suppress some warnings
CFLAGS ?= -Wall -g -O2 \
	-Wno-builtin-declaration-mismatch \
	-Wno-implicit-function-declaration \
	-Wno-pointer-sign \
	-Wno-unused-result
# name of client and server programs
# note: also serve as file stems and target names
CLIENT ?= client
SERVER ?= server

# source directory for the .c files + port number
# note: port 54321 is one of the RFC 6335 IANA dynamic/ephemeral ports
pgms_url = https://www.cs.rpi.edu/~moorthy/Courses/os98/Pgms/
port = 54321

# clean, test are both phony targets
.PHONY: clean test

# run client/server test
# note: main target is test
# note: no @ prefix on commands since we want Make to echo
test: build
	# run server in background listening on port $(port)
	./$(SERVER) $(port) &
	# start client + feed it a default message
	# note: using stdbuf -o0 to disable buffering so output appears in the
	# expected order instead of being delayed due to stdout buffering
	echo "hello from the client" | stdbuf -o0 ./$(CLIENT) localhost $(port)

# disable implicit GNU Make build.sh -> build rule
%: %.sh
# build client + server
# note: provided so build can be separated from test
build: client server

# if CLIENT is renamed provide alias target
ifneq ($(CLIENT),client)
client: $(CLIENT)
endif
# if SERVER is renamed provide alias target
ifneq ($(SERVER),server)
server: $(SERVER)
endif

# client
$(CLIENT): $(CLIENT).c
	$(CC) $(CFLAGS) -o $@ $<

# server
$(SERVER): $(SERVER).c
	$(CC) $(CFLAGS) -o $@ $<

# client source
# note: if cs.rpi.edu certificate is reported as self-signed it is possible
# your system's CA certificate bundle is out of date and requires upgrading.
# e.g. on Ubuntu, after running sudo apt upgrade, use sudo apt install
# ca-certificates to ensure your ca-certificates package is up-to-date
$(CLIENT).c:
	@wget -O $@ $(pgms_url)client.c

# server source
$(SERVER).c:
	@wget -O $@ $(pgms_url)server.c

# cleanup
clean:
	@rm -vf $(CLIENT) $(CLIENT).c $(SERVER) $(SERVER).c
