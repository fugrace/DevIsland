#pragma once
#include <mach/mach.h>
#include <libproc.h>
#include <sys/resource.h>
#include <sys/sysctl.h>
#include <net/if.h>
#include <net/route.h>
#include <stdlib.h>
#include <stdbool.h>
#include <string.h>

typedef struct {
  double ram, swap;
  int pressure;
  uint64_t busy, total;
} Sample;

static inline Sample measure(bool needSwap, bool needPressure) {
  Sample s = {.ram = -1, .swap = -1};
  host_cpu_load_info_data_t cpu = {0};
  mach_msg_type_number_t n = HOST_CPU_LOAD_INFO_COUNT;
  mach_port_t host = mach_host_self();
  if (host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&cpu, &n) == KERN_SUCCESS) {
    for (int i = 0; i < CPU_STATE_MAX; i++) s.total += cpu.cpu_ticks[i];
    s.busy = s.total - cpu.cpu_ticks[CPU_STATE_IDLE];
  }
  vm_statistics64_data_t vm = {0};
  n = HOST_VM_INFO64_COUNT;
  if (host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&vm, &n) == KERN_SUCCESS)
    s.ram = ((double)vm.internal_page_count - vm.purgeable_count + vm.wire_count +
             vm.compressor_page_count) * vm_page_size;
  mach_port_deallocate(mach_task_self(), host);
  struct xsw_usage swap = {0};
  size_t size = sizeof(swap);
  if (needSwap && !sysctlbyname("vm.swapusage", &swap, &size, NULL, 0))
    s.swap = swap.xsu_used;
  size = sizeof(s.pressure);
  if (needPressure && sysctlbyname("kern.memorystatus_vm_pressure_level", &s.pressure,
                                   &size, NULL, 0))
    s.pressure = 0;
  return s;
}

// NET_RT_IFLIST2 supplies 64-bit counters, unlike getifaddrs on macOS.
// Keep physical interfaces separate. utun and bridge traffic can duplicate en traffic.
typedef struct { uint32_t index; uint64_t received, sent; } InterfaceBytes;
static inline int readInterfaces(InterfaceBytes *out, size_t capacity) {
  int mib[] = {CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0};
  size_t size = 0;
  if (sysctl(mib, 6, NULL, &size, NULL, 0) || !size) return -1;
  char *data = malloc(size);
  if (!data) return -1;
  int count = -1;
  if (sysctl(mib, 6, data, &size, NULL, 0)) goto done;
  count = 0;
  for (size_t offset = 0; offset < size;) {
    struct if_msghdr2 header = {0};
    size_t length = size - offset;
    memcpy(&header, data + offset, length < sizeof(header) ? length : sizeof(header));
    if (header.ifm_msglen < 4 || header.ifm_msglen > length) { count = -1; break; }
    offset += header.ifm_msglen;
    if (header.ifm_type != RTM_IFINFO2 || header.ifm_msglen < sizeof(header) ||
        !(header.ifm_flags & IFF_UP)) continue;
    char name[IF_NAMESIZE];
    if (!if_indextoname(header.ifm_index, name) || strncmp(name, "en", 2)) continue;
    if ((size_t)count == capacity) { count = -1; break; }
    out[count++] = (InterfaceBytes){header.ifm_index, header.ifm_data.ifi_ibytes,
                                   header.ifm_data.ifi_obytes};
  }
done:
  free(data);
  return count;
}

typedef struct { uint64_t time, memory, start; } TaskReading;
static inline TaskReading taskReading(int pid) {
  struct rusage_info_v2 r = {0};
  if (proc_pid_rusage(pid, RUSAGE_INFO_V2, (rusage_info_t*)&r)) return (TaskReading){0};
  return (TaskReading){r.ri_user_time + r.ri_system_time, r.ri_phys_footprint,
                       r.ri_proc_start_abstime};
}
