cmake_minimum_required(VERSION 3.20)

##
# ackclient_send.cmake
#
# Execute the ackclient[++] program using input read from a file for testing.
#
# We need this CMake script wrapper as we use cmake -E cat to pipe the file
# contents into the standard input of the ackclient program.
#
# When running this module the following variables are required:
#
#   ACKCLIENT           Path to ackclient or ackclient++
#   ACKCLIENT_INPUT     Path to a text file to use as ackclient[++] input
#
# Any additional parameters passed after -- are passed to ackclient[++].
#
# Example:
#   cmake -DACKCLIENT=/path/to/ackclient -DACKCLIENT_INPUT=/path/to/file \
#       -P /path/to/ackclient_send.cmake -- -p 50000
#

# no-op if not running in script mode
if(NOT CMAKE_SCRIPT_MODE_FILE)
    return()
endif()

# ackclient path required
if(NOT ACKCLIENT)
    message(FATAL_ERROR "ACKCLIENT required")
endif()
# acklient input required
if(NOT ACKCLIENT_INPUT)
    message(FATAL_ERROR "ACKCLIENT_INPUT required")
endif()

# collect all arguments after -- into ackclient_args
set(arg_i 0)
while(arg_i LESS CMAKE_ARGC)
    # if arg is -- we need to start collecting arguments
    if(CMAKE_ARGV${arg_i} STREQUAL "--")
        set(collect_args TRUE)
    # collect argument
    elseif(collect_args)
        list(APPEND ackclient_args "${CMAKE_ARGV${arg_i}}")
    endif()
    # update arg_i and continue
    math(EXPR arg_i "${arg_i} + 1")
endwhile()
# clean up
unset(arg_i)
unset(collect_args)

# run ackclient[++] with given arguments and input
execute_process(
    COMMAND ${CMAKE_COMMAND} -E cat ${ACKCLIENT_INPUT}
    COMMAND ${ACKCLIENT} ${ackclient_args}
    RESULT_VARIABLE ackclient_res
    OUTPUT_VARIABLE ackclient_out
    ERROR_VARIABLE ackclient_out
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_STRIP_TRAILING_WHITESPACE
)
if(ackclient_res)
    message(FATAL_ERROR "ackclient error:\n${ackclient_out}")
endif()

# print output
message(STATUS "${ackclient_out}")
