#include <mach/mach.h>
#include <libproc.h>
#include <sys/resource.h>
#include <sys/sysctl.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <net/if_dl.h>
#include <string.h>
typedef struct { double ram,swap; int pressure; uint64_t down,up,busy,total; } Sample;
static inline Sample measure(void) {
 Sample s={0};
 host_cpu_load_info_data_t cpu={0}; mach_msg_type_number_t n=HOST_CPU_LOAD_INFO_COUNT;
 mach_port_t host=mach_host_self();
 if(host_statistics(host,HOST_CPU_LOAD_INFO,(host_info_t)&cpu,&n)==KERN_SUCCESS){
  for(int i=0;i<CPU_STATE_MAX;i++) s.total+=cpu.cpu_ticks[i];
  s.busy=s.total-cpu.cpu_ticks[CPU_STATE_IDLE];
 }
 vm_statistics64_data_t vm={0}; n=HOST_VM_INFO64_COUNT;
 if(host_statistics64(host,HOST_VM_INFO64,(host_info64_t)&vm,&n)==KERN_SUCCESS)
 s.ram=((double)vm.internal_page_count-vm.purgeable_count+vm.wire_count+vm.compressor_page_count)*vm_page_size;
 mach_port_deallocate(mach_task_self(),host);
 struct xsw_usage swap={0}; size_t size=sizeof(swap);
 sysctlbyname("vm.swapusage",&swap,&size,NULL,0); s.swap=swap.xsu_used;
 size=sizeof(s.pressure); sysctlbyname("kern.memorystatus_vm_pressure_level",&s.pressure,&size,NULL,0);
 struct ifaddrs *list=NULL;
 if(!getifaddrs(&list)){
  for(struct ifaddrs *p=list;p;p=p->ifa_next){
   if(!p->ifa_addr||p->ifa_addr->sa_family!=AF_LINK||!p->ifa_data||strncmp(p->ifa_name,"en",2))continue;
   struct if_data *d=p->ifa_data; s.down+=d->ifi_ibytes; s.up+=d->ifi_obytes;
  }
  freeifaddrs(list);
 }
 return s;
}
typedef struct {uint64_t time,memory,start;} TaskReading;
static inline TaskReading taskReading(int pid){
 struct rusage_info_v2 r={0};
 if(proc_pid_rusage(pid,RUSAGE_INFO_V2,(rusage_info_t*)&r))return (TaskReading){0};
 return (TaskReading){r.ri_user_time+r.ri_system_time,r.ri_phys_footprint,r.ri_proc_start_abstime};
}
