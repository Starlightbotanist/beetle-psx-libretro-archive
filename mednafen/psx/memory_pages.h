#ifndef PSX_MEMORY_PAGES_H
#define PSX_MEMORY_PAGES_H

#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <boolean.h>

#define MEMORY_PAGE_BYTES 4096

typedef struct
{
   unsigned refs;
   uint8_t data[MEMORY_PAGE_BYTES];
} MemoryPage;

typedef struct
{
   MemoryPage **pages;
   size_t count;
} MemoryPages;

static uint64_t memory_pages_live, memory_pages_peak;
static uint64_t memory_pages_created, memory_pages_shared, memory_pages_restored;

static void memory_pages_free(MemoryPages *state)
{
   size_t i;
   for (i = 0; i < state->count; i++)
      if (state->pages[i] && !--state->pages[i]->refs)
      {
         free(state->pages[i]);
         memory_pages_live -= MEMORY_PAGE_BYTES;
      }
   free(state->pages);
   memset(state, 0, sizeof(*state));
}

/* Compare enhanced bytes, never their native-resolution samples. */
static bool memory_pages_save(MemoryPages *state, const void *data,
      size_t bytes, const MemoryPages *reference)
{
   MemoryPages next;
   size_t i;
   if (bytes % MEMORY_PAGE_BYTES)
      return false;
   next.count = bytes / MEMORY_PAGE_BYTES;
   next.pages = (MemoryPage **)calloc(next.count, sizeof(*next.pages));
   if (!next.pages)
      return false;
   for (i = 0; i < next.count; i++)
   {
      const uint8_t *src = (const uint8_t *)data + i * MEMORY_PAGE_BYTES;
      MemoryPage *page = reference && reference->count == next.count ? reference->pages[i] : NULL;
      if (page && !memcmp(page->data, src, MEMORY_PAGE_BYTES))
      {
         page->refs++;
         memory_pages_shared++;
      }
      else
      {
         page = (MemoryPage *)malloc(sizeof(*page));
         if (!page)
         {
            memory_pages_free(&next);
            return false;
         }
         page->refs = 1;
         memcpy(page->data, src, MEMORY_PAGE_BYTES);
         memory_pages_live += MEMORY_PAGE_BYTES;
         if (memory_pages_live > memory_pages_peak)
            memory_pages_peak = memory_pages_live;
         memory_pages_created++;
      }
      next.pages[i] = page;
   }
   memory_pages_free(state);
   *state = next;
   return true;
}

static void memory_pages_load(const MemoryPages *state, void *data)
{
   size_t i;
   for (i = 0; i < state->count; i++)
   {
      uint8_t *dst = (uint8_t *)data + i * MEMORY_PAGE_BYTES;
      if (memcmp(dst, state->pages[i]->data, MEMORY_PAGE_BYTES))
      {
         memcpy(dst, state->pages[i]->data, MEMORY_PAGE_BYTES);
         memory_pages_restored += MEMORY_PAGE_BYTES;
      }
   }
}

#endif
