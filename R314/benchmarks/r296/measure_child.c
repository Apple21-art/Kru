/* Benchmark-only RSS accounting helper; never used by Kru builds/runtime. */
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
#include <stdio.h>
#include <fcntl.h>
#include <stdlib.h>
int main(int argc,char **argv){
 if(argc<2)return 2;
 pid_t p=fork();if(p<0)return 3;
 if(!p){int f=open("/dev/null",O_WRONLY);if(f>=0){dup2(f,1);dup2(f,2);}execvp(argv[1],argv+1);_exit(127);}
 int status;struct rusage r;if(wait4(p,&status,0,&r)<0)return 4;
 printf("%ld\n",r.ru_maxrss);
 return WIFEXITED(status)?WEXITSTATUS(status):128+WTERMSIG(status);
}
