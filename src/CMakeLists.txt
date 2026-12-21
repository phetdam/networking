cmake_minimum_required(VERSION ${CMAKE_MINIMUM_REQUIRED_VERSION})

# C socket support library
add_subdirectory(pdnnet)

# not written portably (yet)
if(UNIX)
    # C toy acknowledgment client
    add_executable(ackclient ackclient.c)
    target_link_libraries(ackclient PRIVATE pdnnet)
    # C toy acknowledgment server
    add_executable(ackserver ackserver.c)
    target_link_libraries(ackserver PRIVATE pdnnet)
    # unnecessary, but demonstrate how we can redefine some command-line option
    # default during compilation. here we update max read size, i.e. number of
    # bytes every read/recv requests, and max number of allowed connections
    target_compile_definitions(
        ackserver
        PRIVATE
            PDNNET_CLIOPT_MESSAGE_BYTES_MAX=4096
            PDNNET_ADD_CLIOPT_MAX_CONNECT_DEFAULT=5
    )
    # -h, --help tests
    foreach(prog ackclient ackserver)
        add_test(NAME ${prog}_h COMMAND ${prog} -h)
        add_test(NAME ${prog}_help COMMAND ${prog} --help)
        # TODO: may remove once we have cliopt_test
        set_tests_properties(
            ${prog}_h ${prog}_help PROPERTIES
            PASS_REGULAR_EXPRESSION "Usage: ${prog}"
        )
    endforeach()
    # test standard ack client/server config
    # start ackserver on port 50000. output is redirected to a log file so we
    # can capture the reported PID + prevent CTest from waiting for stdout,
    # stderr EOF, from child process descriptors. for details see
    # https://gitlab.kitware.com/cmake/cmake/-/work_items/16502#note_272850
    # note: running verbosely so we get more logging
    add_test(
        NAME ackserver_start
        COMMAND ackserver
                    -v -p 50000
                    -l $<TARGET_FILE_DIR:ackserver>/ackserver.log
    )
    set_tests_properties(
        ackserver_start PROPERTIES
        FIXTURES_SETUP ackserver
    )
    # test sending ackclient payloads to ackserver
    foreach(i RANGE 1 3)
        add_test(
            NAME ackclient_send_${i}
            COMMAND ${CMAKE_COMMAND}
                    -DACKCLIENT=$<TARGET_FILE:ackclient>
                    -DACKCLIENT_INPUT=${PROJECT_SOURCE_DIR}/test/ack_payload_${i}
                    -P ${PROJECT_SOURCE_DIR}/test/ackclient_send.cmake
                    -- -p 50000
        )
        set_tests_properties(
            ackclient_send_${i} PROPERTIES
            FIXTURES_REQUIRED ackserver
            PASS_REGULAR_EXPRESSION "Acknowledged message received"
        )
    endforeach()
    # stop ackserver running on port 50000 with the PID specified in the log
    add_test(
        NAME ackserver_stop
        COMMAND ${CMAKE_COMMAND}
                -DACKSERVER_LOG=$<TARGET_FILE_DIR:ackserver>/ackserver.log
                -P ${PROJECT_SOURCE_DIR}/test/ackserver_stop.cmake
    )
    set_tests_properties(
        ackserver_stop PROPERTIES
        FIXTURES_CLEANUP ackserver
    )
endif()
# C++ toy acknowledgment client
add_executable(ackclient++ ackclient++.cc)
target_link_libraries(ackclient++ PRIVATE pdnnet++)
# C++ toy acknowledgment server
add_executable(ackserver++ ackserver++.cc)
target_link_libraries(ackserver++ PRIVATE pdnnet++)
# C++ toy echo client
add_executable(echoclient echoclient.cc)
target_link_libraries(echoclient PRIVATE pdnnet++)
# C++ toy echo server
add_executable(echoserver echoserver.cc)
target_link_libraries(echoserver PRIVATE pdnnet++)

# C++ toy HTTPS client
add_executable(httpsclient httpsclient.cc)
target_link_libraries(httpsclient PRIVATE pdnnet++)
# different platforms require different TLS libraries
if(WIN32)
    target_link_libraries(httpsclient PRIVATE secur32)
else()  # UNIX
    target_link_libraries(httpsclient PRIVATE crypto ssl)
endif()
# TODO: should add pdnnet_inet_check to determine whether or not we are
# connected to the Internet which will help conditionally skip tests
add_test(NAME httpsclient COMMAND httpsclient)

# list of portable executable targets
set(
    PDNNET_PROGRAMS
        ackclient++
        ackserver++
        echoclient
        echoserver
        httpsclient
)
# note: ackclient, ackserver not available for Windows
if(UNIX)
    list(PREPEND PDNNET_PROGRAMS ackclient ackserver)
endif()
# install rule for all executable targets
# TODO: maybe don't install them? they're not all that useful
install(TARGETS ${PDNNET_PROGRAMS})
