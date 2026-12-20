SECTIONS
{
   spyro_fps_state = 0x80814000;
   spyro_extra = spyro_fps_state + 4;
   spyro_saved_sp = spyro_fps_state + 8;
   spyro_valid = spyro_fps_state + 12;
   spyro_stack = 0x80820000;
   draw = 0x8001ed5c;
   put_draw_env = 0x8005fdd8;
   join_table = 0x80016784;
   draw_table = 0x8005fd64;
   draw_sync = 0x8005f764;
   /* A restored draw can return to any of the three earlier routines.
      Keep the same pose history and put new code below the stack. */
   .history 0x80818000 (NOLOAD) : { *(.bss*) }
   ASSERT(. <= 0x8081d000, "Spyro FPS history overlaps code")
   .fps 0x8081d000 : {
      *(.entry) *(.text*) *(.rodata*)
      spyro_fps_end = .;
   }
   ASSERT(spyro_fps_end <= spyro_stack - 0x2000, "Spyro FPS code overlaps stack")
   /DISCARD/ : { *(*) }
}
