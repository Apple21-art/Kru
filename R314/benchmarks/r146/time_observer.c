/* Development-only wait4 RSS observer for this container, which lacks GNU time.
 * Supports the -f %M -o FILE command form used by existing benchmark tests.
 * Reports kernel ru_maxrss in KiB, including the usual high-water limitations.
 * Never installed in, linked into, or invoked by normal Kru builds.
 */
#define _GNU_SOURCE
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
int main(int argc,char**argv){
 if(argc<6||strcmp(argv[1],"-f")||strcmp(argv[2],"%M")||strcmp(argv[3],"-o")){fputs("R146 wait4 observer: expected -f %M -o FILE COMMAND...\n",stderr);return 2;}
 pid_t child=fork();if(child<0)return 2;
 if(!child){execvp(argv[5],argv+5);_exit(127);}
 int status;struct rusage usage;pid_t result;
 do{result=wait4(child,&status,0,&usage);}while(result<0&&errno==EINTR);
 if(result<0)return 2;
 FILE*f=fopen(argv[4],"w");if(!f)return 2;
 int rc=fprintf(f,"%ld\n",usage.ru_maxrss)<0;rc|=fclose(f)!=0;if(rc)return 2;
 return WIFEXITED(status)?WEXITSTATUS(status):128+WTERMSIG(status);
}
