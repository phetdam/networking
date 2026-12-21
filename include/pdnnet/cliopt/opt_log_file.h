/**
 * @file cliopt/opt_log_file.h
 * @author Derek Huang
 * @brief C/C++ header for the cliopt log file option
 * @copyright MIT License
 */

#ifndef PDNNET_CLIOPT_OPT_LOG_FILE_H_
#define PDNNET_CLIOPT_OPT_LOG_FILE_H_

// facilitate editing in VS Code or Visual Studio
#ifdef __INTELLISENSE__
#define PDNNET_ADD_CLIOPT_LOG_FILE
#endif  // __INTELLISENSE__

// log file to redirect stdout/stderr to
#if defined(PDNNET_ADD_CLIOPT_LOG_FILE)
#if defined(_WIN32)
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif  // WIN32_LEAN_AND_MEAN
#include <Windows.h>
#include <WinBase.h>
#include <errhandlingapi.h>
#include <fileapi.h>
#else
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
#endif  // !defined(_WIN32)

#ifndef _WIN32
#include <errno.h>
#endif  // _WIN32
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "pdnnet/common.h"
#include "pdnnet/cliopt/common.h"

#define PDNNET_CLIOPT_LOG_FILE_SHORT_OPTION "-l"
#define PDNNET_CLIOPT_LOG_FILE_OPTION "--log-file"
#define PDNNET_CLIOPT_LOG_FILE_ARG_NAME "LOG_FILE"
static const char* PDNNET_CLIOPT(log_file) = NULL;
#define PDNNET_CLIOPT_LOG_FILE_USAGE \
  "  " \
    PDNNET_CLIOPT_LOG_FILE_SHORT_OPTION ", " \
    PDNNET_CLIOPT_LOG_FILE_OPTION " " \
    PDNNET_CLIOPT_LOG_FILE_ARG_NAME \
    "\n" \
    "                        Log file to redirect stdout and stderr to. The\n" \
    "                        file's parent path must already exist. If not\n" \
    "                        provided, stdout and stderr are not redirected.\n"

/**
 * Check that the log file's parent path exists.
 *
 * @todo Factor out this long and dirty function for Windows and POSIX.
 *
 * @param arg String log file path
 * @returns `true` on success, `false` otherwise.
 */
static bool
pdnnet_cliopt_check_log_file(const char* arg) PDNNET_NOEXCEPT
{
  // path length
  size_t arg_len = strlen(arg);
  // empty
  if (!arg_len) {
    fprintf(stderr, "Error: Cannot provide an empty path\n");
    return false;
  }
  // locate first path separator (NULL if just the file name)
  const char* dir_end = strrchr(arg, PDNNET_PATH_SEP_CHAR);
  // also handle '/' on Windows
#ifdef _WIN32
  {
    const char* new_dir_end = strrchr(arg, '/');
    // use larger pointer
    if (new_dir_end > dir_end)
      dir_end = new_dir_end;
  }
#endif  // _WIN32
  // if NULL, we are done, as this indicates current directory. set + return
  if (!dir_end) {
    PDNNET_CLIOPT(log_file) = arg;
    return true;
  }
#if defined(_WIN32)
  // starting directory path
  char orig_dir[MAX_PATH];
  // exceeds maximum
  // note: +1 for null terminator
  if (1 + dir_end - arg > MAX_PATH) {
    fprintf(stderr, "Error: Directory name exceeds MAX_PATH chars\n");
    return false;
  }
  // copy into orig_dir + null terminate
  strncpy(orig_dir, arg, dir_end - arg);
  orig_dir[dir_end - arg] = '\0';
  // pointer for errors (more than large enough for system error message)
  char win32_err[512];
  // get full path name
  char dir_path[MAX_PATH];
  DWORD res = GetFullPathNameA(orig_dir, sizeof dir_path, dir_path, NULL);
  if (!res) {
    res = !FormatMessageA(
      FORMAT_MESSAGE_FROM_SYSTEM |
      FORMAT_MESSAGE_IGNORE_INSERTS,  // dwFlags
      NULL,                           // lpSource
      GetLastError(),                 // dwMessageId
      0,                              // dwLanguageId
      win32_err,                      // lpBuffer
      sizeof win32_err,               // nSize
      NULL                            // Arguments
    );
    // FormatMessageA() failed
    if (!res)
      fprintf(stderr, "Error: FormatMessageA() failed: %lu\n", GetLastError());
    // print error message
    else
      fprintf(stderr, "Error: GetFullPathNameA(): %s\n", res);
    return false;
  }
  // get attributes of directory
  DWORD dir_attr = GetFileAttributesA(dir_path);
  // if error, then shouldn't exist
  if (dir_attr == INVALID_FILE_ATTRIBUTES) {
    // TODO: move this into a separate function
    res = !FormatMessageA(
      FORMAT_MESSAGE_FROM_SYSTEM |
      FORMAT_MESSAGE_IGNORE_INSERTS,  // dwFlags
      NULL,                           // lpSource
      GetLastError(),                 // dwMessageId
      0,                              // dwLanguageId
      win32_err,                      // lpBuffer
      sizeof win32_err,               // nSize
      NULL                            // Arguments
    );
    if (!res)
      fprintf(stderr, "Error: FormatMessageA() failed: %lu\n", GetLastError());
    else
      fprintf(stderr, "Error: GetFileAttributesA(): %s\n", res);
    return false;
  }
#else
  // starting directory path
  char orig_dir[1024];
  // exceeds maximum
  // note: +1 for null terminator
  if (1 + dir_end - arg > sizeof orig_dir) {
    fprintf(stderr, "Error: Directory name exceeds %lu chars\n", sizeof orig_dir);
    return false;
  }
  // copy into orig_dir + null terminate
  strncpy(orig_dir, arg, dir_end - arg);
  orig_dir[dir_end - arg] = '\0';
  // get full path name
  char* dir_path = realpath(orig_dir, NULL);
  if (!dir_path) {
    fprintf(stderr, "Error: realpath(): %s\n", strerror(errno));
    return false;
  }
  // check directory
  struct stat dir_stat;
  // clean up + handle error
  if (stat(dir_path, &dir_stat) < 0) {
    free(dir_path);
    switch (errno) {
    // doesn't exit
    case ENOENT:
      fprintf(stderr, "Error: Parent path %s does not exist\n", dir_path);
      break;
    default:
      fprintf(stderr, "Error: stat(): %s\n", strerror(errno));
      break;
    }
    return false;
  }
  // success, so just clean up
  free(dir_path);
#endif  // !defined(_WIN32)
  // path is ok so set log file path + return
  PDNNET_CLIOPT(log_file) = arg;
  return true;
}

/**
 * Parsing logic for matching and handling the log file path.
 *
 * @param argc Argument count from `main`
 * @param argv Argument vector from `main`
 * @param i Index to current argument
 */
#define PDNNET_CLIOPT_LOG_FILE_PARSE_CASE(argc, argv, i) \
  PDNNET_CLIOPT_PARSE_MATCHES( \
    argv, \
    i, \
    PDNNET_CLIOPT_LOG_FILE_SHORT_OPTION, \
    PDNNET_CLIOPT_LOG_FILE_OPTION \
  ) { \
    /* not enough arguments */ \
    if (++i >= argc) { \
      fprintf( \
        stderr, \
        "Error: Missing argument for " \
        PDNNET_CLIOPT_LOG_FILE_SHORT_OPTION ", " \
        PDNNET_CLIOPT_LOG_FILE_OPTION "\n" \
      ); \
      return false; \
    } \
    /* check that log file directory exists */ \
    if (!pdnnet_cliopt_check_log_file(argv[i])) \
      return false; \
  }
#else
#define PDNNET_CLIOPT_LOG_FILE_USAGE ""
#define PDNNET_CLIOPT_LOG_FILE_PARSE_CASE(argc, argv, i)
#endif  // !defined(PDNNET_ADD_CLIOPT_LOG_FILE)

#endif  // PDNNET_CLIOPT_OPT_LOG_FILE_H_
