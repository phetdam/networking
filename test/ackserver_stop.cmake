cmake_minimum_required(VERSION 3.20)

##
# ackserver_stop.cmake
#
# Parse the ackserver[++] log file for the corresponding PID and kill it.
#
# Since the PID is written to a log file if redirected by ackserver[++] we can
# just regex search the log file to match the PID and then kill said PID. This
# is a bit more graceful than using pkill (POSIX) or taskkill /f /im (Windows)
# since these two calls would kill all matching instances.
#
# When running this module the following variables are required:
#
#   ACKSERVER_LOG       Path to the ackserver[++] log file
#
# Example:
#   cmake -DACKSERVER_LOG=/path/to/ackserver.log \
#       -P /path/to/ackserver_kill.cmake
#

# no-op if not running in script mode
if(NOT CMAKE_SCRIPT_MODE_FILE)
    return()
endif()

# ackserver log file required
if(NOT ACKSERVER_LOG)
    message(FATAL_ERROR "ACKSERVER_LOG required")
endif()

# parse log file for PID + keep only PID
file(STRINGS "${ACKSERVER_LOG}" ackserver_pid REGEX "PID:[ ]+([0-9]+)")
string(REGEX REPLACE "[^0-9]+([0-9]+)" "\\1" ackserver_pid "${ackserver_pid}")

# on Windows use taskkill /f /pid
if(WIN32)
    set(kill_cmd taskkill /f /pid)
else()
    set(kill_cmd kill)
endif()
# run kill command on PID
execute_process(
    COMMAND ${kill_cmd} ${ackserver_pid}
    RESULT_VARIABLE kill_res
    OUTPUT_VARIABLE kill_out
    ERROR_VARIABLE kill_out
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_STRIP_TRAILING_WHITESPACE
)
if(kill_res)
    message(FATAL_ERROR "${kill_cmd} error:\n${kill_out}")
endif()

# print output if any (kill doesn't produce output on success)
if(kill_out)
    message(STATUS "${kill_out}")
endif()
# done
message(STATUS "PID ${ackserver_pid} killed")
