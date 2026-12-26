/* glibc malloc's figures for the soak check (GCLOUD_SOAK_MALLOC):
   mallinfo2 and malloc_trim. Elsewhere, -1 and nothing. */

#include <caml/mlvalues.h>
#include <caml/alloc.h>
#include <caml/memory.h>

#if defined(__GLIBC__) && \
    (__GLIBC__ > 2 || (__GLIBC__ == 2 && __GLIBC_MINOR__ >= 33))
#include <malloc.h>
#define SOAK_GLIBC_MALLOC 1
#endif

/* The brk heap's size (arena), the bytes in use there (uordblks), the
   bytes free there (fordblks), the bytes in mmapped chunks (hblkhd). */
CAMLprim value soak_mallinfo(value unit)
{
  CAMLparam1(unit);
  CAMLlocal1(r);
  long arena = -1, used = -1, unused = -1, mmapped = -1;
#ifdef SOAK_GLIBC_MALLOC
  struct mallinfo2 m = mallinfo2();
  arena = m.arena;
  used = m.uordblks;
  unused = m.fordblks;
  mmapped = m.hblkhd;
#endif
  r = caml_alloc_tuple(4);
  Store_field(r, 0, Val_long(arena));
  Store_field(r, 1, Val_long(used));
  Store_field(r, 2, Val_long(unused));
  Store_field(r, 3, Val_long(mmapped));
  CAMLreturn(r);
}

CAMLprim value soak_malloc_trim(value unit)
{
#ifdef SOAK_GLIBC_MALLOC
  malloc_trim(0);
#endif
  return Val_unit;
}
