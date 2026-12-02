/* Developer-only execution observer. Never linked into Kru or shipped Daily.
 * Linux seccomp notification supervises actual execve/execveat attempts. This
 * observer is a test, not a sandbox boundary for hostile mutable pathname data.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <poll.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/uio.h>
#include <sys/wait.h>
#include <unistd.h>
#include <limits.h>
static void die(const char *s){perror(s);exit(77);}
static void quote(FILE *f,const char *s){fputc('"',f);for(;*s;s++){unsigned char c=*s;if(c=='"'||c=='\\'){fputc('\\',f);fputc(c,f);}else if(c<32)fprintf(f,"\\u%04x",c);else fputc(c,f);}fputc('"',f);}
static int send_fd(int socket,int fd){char b='x';struct iovec iov={&b,1};char buf[CMSG_SPACE(sizeof(int))]={0};struct msghdr msg={0};msg.msg_iov=&iov;msg.msg_iovlen=1;msg.msg_control=buf;msg.msg_controllen=sizeof(buf);struct cmsghdr *c=CMSG_FIRSTHDR(&msg);c->cmsg_level=SOL_SOCKET;c->cmsg_type=SCM_RIGHTS;c->cmsg_len=CMSG_LEN(sizeof(int));memcpy(CMSG_DATA(c),&fd,sizeof(fd));return sendmsg(socket,&msg,0)==1?0:-1;}
static int get_fd(int socket){char b;struct iovec iov={&b,1};char buf[CMSG_SPACE(sizeof(int))];struct msghdr msg={0};msg.msg_iov=&iov;msg.msg_iovlen=1;msg.msg_control=buf;msg.msg_controllen=sizeof(buf);if(recvmsg(socket,&msg,0)!=1)return -1;struct cmsghdr *c=CMSG_FIRSTHDR(&msg);int fd=-1;if(c&&c->cmsg_level==SOL_SOCKET&&c->cmsg_type==SCM_RIGHTS)memcpy(&fd,CMSG_DATA(c),sizeof(fd));return fd;}
static int remote_string(pid_t pid,uint64_t address,char out[PATH_MAX]){
 size_t off=0;while(off<PATH_MAX-1){char block[32];struct iovec l={block,sizeof(block)},r={(void *)(uintptr_t)(address+off),sizeof(block)};ssize_t n=process_vm_readv(pid,&l,1,&r,1,0);
 if(n<=0){char mem[64];snprintf(mem,sizeof(mem),"/proc/%d/mem",pid);int fd=open(mem,O_RDONLY|O_CLOEXEC);if(fd<0){fprintf(stderr,"exec observer memory read pid=%d errno=%d\n",pid,errno);return -1;}n=pread(fd,block,sizeof(block),(off_t)(address+off));int err=errno;close(fd);if(n<=0){fprintf(stderr,"exec observer pread pid=%d errno=%d\n",pid,err);return -1;}}
for(ssize_t i=0;i<n;i++){out[off++]=block[i];if(!block[i])return 0;if(off==PATH_MAX-1)break;}}out[off]=0;return -1;
}
static int canonical(pid_t pid,int nr,const struct seccomp_data *d,const char *name,char out[PATH_MAX]){
 char start[PATH_MAX],path[PATH_MAX];
 if(nr==SYS_execveat && (!name[0]||name[0]!='/')){
  snprintf(path,sizeof(path),"/proc/%d/fd/%d",pid,(int)d->args[0]);ssize_t n=readlink(path,start,sizeof(start)-1);if(n<0)return -1;start[n]=0;
  if(!name[0])return realpath(start,out)?0:-1;
 }else if(name[0]!='/'){
  snprintf(path,sizeof(path),"/proc/%d/cwd",pid);ssize_t n=readlink(path,start,sizeof(start)-1);if(n<0)return -1;start[n]=0;
 }else return realpath(name,out)?0:-1;
 if(strlen(start)+strlen(name)+2>sizeof(path))return -1;
 strcpy(path,start);strcat(path,"/");strcat(path,name);return realpath(path,out)?0:-1;
}
int main(int argc,char **argv){
 if(argc<5){fprintf(stderr,"usage: exec_watch REPORT ALLOWED_ROOT [ALLOWED_ROOT...] -- COMMAND [ARGS...]\n");return 2;}
 int sep=3;while(sep<argc&&strcmp(argv[sep],"--"))sep++;if(sep==argc||sep+1==argc)return 2;
 char **allowed=calloc((size_t)sep,sizeof(char*));if(!allowed)die("calloc");int roots=0;
 for(int i=2;i<sep;i++){allowed[roots]=realpath(argv[i],NULL);if(!allowed[roots])die("allowed root");roots++;}
 FILE *log=fopen(argv[1],"w");if(!log)die("report");
 int pair[2];if(socketpair(AF_UNIX,SOCK_DGRAM|SOCK_CLOEXEC,0,pair))die("socketpair");pid_t child=fork();if(child<0)die("fork");
 if(!child){close(pair[0]);fclose(log);struct sock_filter code[]={
  BPF_STMT(BPF_LD|BPF_W|BPF_ABS,offsetof(struct seccomp_data,arch)),
  BPF_JUMP(BPF_JMP|BPF_JEQ|BPF_K,AUDIT_ARCH_X86_64,1,0),
  BPF_STMT(BPF_RET|BPF_K,SECCOMP_RET_KILL_PROCESS),
  BPF_STMT(BPF_LD|BPF_W|BPF_ABS,offsetof(struct seccomp_data,nr)),
  BPF_JUMP(BPF_JMP|BPF_JEQ|BPF_K,SYS_execve,0,1),
  BPF_STMT(BPF_RET|BPF_K,SECCOMP_RET_USER_NOTIF),
  BPF_JUMP(BPF_JMP|BPF_JEQ|BPF_K,SYS_execveat,0,1),
  BPF_STMT(BPF_RET|BPF_K,SECCOMP_RET_USER_NOTIF),
  BPF_STMT(BPF_RET|BPF_K,SECCOMP_RET_ALLOW)};
  struct sock_fprog prog={(unsigned short)(sizeof(code)/sizeof(code[0])),code};
  if(prctl(PR_SET_NO_NEW_PRIVS,1,0,0,0))_exit(77);
  int fd=(int)syscall(SYS_seccomp,SECCOMP_SET_MODE_FILTER,SECCOMP_FILTER_FLAG_NEW_LISTENER,&prog);
  if(fd<0){int bad=-errno;send(pair[1],&bad,sizeof(bad),0);_exit(77);}
  if(send_fd(pair[1],fd)){_exit(77);}
  close(fd);close(pair[1]);
  execv(argv[sep+1],&argv[sep+1]);_exit(errno==EACCES?126:127);
 }
 close(pair[1]);int listener=get_fd(pair[0]);close(pair[0]);if(listener<0){int status;waitpid(child,&status,0);fprintf(log,"{\"supported\":false,\"reason\":\"seccomp notification listener unavailable\"}\n");fclose(log);return 77;}
 fprintf(log,"{\"supported\":true,\"method\":\"actual execve/execveat seccomp notification with parent pathname reads; allowed-root ELF-only policy\",\"execs\":[");
 int first=1,denied=0,events=0,status=0;
 for(;;){
  pid_t w=waitpid(child,&status,WNOHANG);if(w==child)break;if(w<0&&errno!=EINTR)die("waitpid");
  struct pollfd poller={listener,POLLIN,0};int ready=poll(&poller,1,20);if(ready<0){if(errno==EINTR)continue;die("poll");}if(!ready)continue;
  struct seccomp_notif req={0};if(ioctl(listener,SECCOMP_IOCTL_NOTIF_RECV,&req)){if(errno==EINTR||errno==ENOENT)continue;die("notif recv");}
  struct seccomp_notif_resp resp={0};resp.id=req.id;char name[PATH_MAX]={0},path[PATH_MAX]={0};uint64_t ptr=req.data.args[req.data.nr==SYS_execve?0:1];int got=remote_string((pid_t)req.pid,ptr,name),resolved=got==0?canonical((pid_t)req.pid,req.data.nr,&req.data,name,path):-1;int okay=0,elf=0;
  if(!resolved){int fd=open(path,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);unsigned char magic[4];if(fd>=0){elf=read(fd,magic,4)==4&&!memcmp(magic,"\177ELF",4);close(fd);}if(elf)for(int i=0;i<roots;i++){size_t n=strlen(allowed[i]);if(!strcmp(path,allowed[i])||(!strncmp(path,allowed[i],n)&&path[n]=='/')){okay=1;break;}}}
  if(!first){fputc(',',log);}
  first=0;events++;fprintf(log,"{\"pid\":%u,\"syscall\":%d,\"requested\":",req.pid,req.data.nr);quote(log,name);fprintf(log,",\"canonical\":");quote(log,path);fprintf(log,",\"readable\":%s,\"elf\":%s,\"allowed\":%s}",got==0?"true":"false",elf?"true":"false",okay?"true":"false");fflush(log);
  if(okay)resp.flags=SECCOMP_USER_NOTIF_FLAG_CONTINUE;else{resp.error=-EACCES;denied++;}
  if(ioctl(listener,SECCOMP_IOCTL_NOTIF_SEND,&resp)&&errno!=ENOENT)die("notif send");
 }
 int code=WIFEXITED(status)?WEXITSTATUS(status):128+WTERMSIG(status);
 fprintf(log,"],\"events\":%d,\"denied\":%d,\"exit_code\":%d}\n",events,denied,code);fclose(log);close(listener);for(int i=0;i<roots;i++)free(allowed[i]);free(allowed);return code;
}
