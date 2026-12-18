#define _POSIX_C_SOURCE 200809L
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <grp.h>
#include <inttypes.h>
#include <pwd.h>
#include <stdio.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static int visible(const struct dirent *entry) {
    return entry->d_name[0] != '.';
}

static int details(int dir, const char *name) {
    struct stat s;
    if (fstatat(dir, name, &s, AT_SYMLINK_NOFOLLOW)) { perror(name); return 1; }
    char mode[] = "----------";
    const char bits[] = "rwxrwxrwx";
    if (S_ISDIR(s.st_mode)) mode[0] = 'd';
    else if (S_ISLNK(s.st_mode)) mode[0] = 'l';
    else if (S_ISFIFO(s.st_mode)) mode[0] = 'p';
    else if (S_ISSOCK(s.st_mode)) mode[0] = 's';
    else if (S_ISBLK(s.st_mode)) mode[0] = 'b';
    else if (S_ISCHR(s.st_mode)) mode[0] = 'c';
    for (unsigned i = 0; i < 9; ++i)
        if (s.st_mode & (0400u >> i)) mode[1 + i] = bits[i];
    if (s.st_mode & S_ISUID) mode[3] = mode[3] == 'x' ? 's' : 'S';
    if (s.st_mode & S_ISGID) mode[6] = mode[6] == 'x' ? 's' : 'S';
    if (s.st_mode & 01000) mode[9] = mode[9] == 'x' ? 't' : 'T';
    char date[32] = "?";
    struct tm tm;
    if (localtime_r(&s.st_mtime, &tm))
        strftime(date, sizeof date, "%Y-%m-%d %H:%M", &tm);
    const struct passwd *pw = getpwuid(s.st_uid);
    const struct group *gr = getgrgid(s.st_gid);
    printf("%s %3ju ", mode, (uintmax_t)s.st_nlink);
    if (pw) printf("%s ", pw->pw_name); else printf("%ju ", (uintmax_t)s.st_uid);
    if (gr) printf("%s ", gr->gr_name); else printf("%ju ", (uintmax_t)s.st_gid);
    printf("%9jd %s ", (intmax_t)s.st_size, date);
    return 0;
}

int main(int argc, char **argv) {
    int opt, full = 0;
    while ((opt = getopt(argc, argv, "l")) != -1) {
        if (opt != 'l') return 2;
        full = 1;
    }
    if (argc - optind > 1) { fputs("Usage: list [-l] [directory]\n", stderr); return 2; }
    const char *path = optind < argc ? argv[optind] : ".";
    DIR *dir = opendir(path);
    if (!dir) { perror(path); return 1; }
    const int fd = dirfd(dir);
    if (fd < 0) { perror(path); closedir(dir); return 1; }
    int failed = 0;
    for (;;) {
        errno = 0;
        const struct dirent *entry = readdir(dir);
        if (!entry) {
            if (errno) { perror(path); failed = 1; }
            break;
        }
        if (!visible(entry)) continue;
        if (full && details(fd, entry->d_name)) { failed = 1; continue; }
        puts(entry->d_name);
    }
    return closedir(dir) != 0 || failed;
}
