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
    endforeach()
    # test standard ack client/server config
    # start ackserver on port 50000. output is redirected to a log file so we
    # can capture the reported PID + prevent CTest from waiting for stdout,
    # stderr EOF, from child process descriptors. see
    # https://gitlab.kitware.com/cmake/cmake/-/work_items/16502#note_272850
    #[=[
    add_test(
        NAME ackserver_1_start
        COMMAND ackserver
                    -v -p 50000
                    -l $<TARGET_FILE_DIR:ackserver>/ackserver_1.log
    )
    set_tests_properties(
        ackserver_start_1 PROPERTIES
        FIXTURES_SETUP ackserver_1
    )
    ]=]
    # TODO: start ackclient on port 50000 and read from stdin
    # TODO: stop ackserver running on port 50000. use CMake script to read the
    # log file, look for PID=[0-9]+, and then call kill <PID>. if we support
    # Windows we would use taskkill /pid <PID> instead
    #[=[
    add_test(
        NAME ackserver_1_stop
        COMMAND
    )
    ]=]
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
