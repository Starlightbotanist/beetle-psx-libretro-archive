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
   /* Leave the previous redraw routines intact for restored states. */
   .fps 0x80816000 : {
      *(.entry) *(.text*) *(.rodata*)
      spyro_fps_end = .;
   }
   ASSERT(spyro_fps_end <= 0x80818000, "Spyro FPS code exceeds its reservation")
   .history 0x80818000 (NOLOAD) : { *(.bss*) }
   ASSERT(. <= spyro_stack - 0x2000, "Spyro FPS history overlaps stack")
   /DISCARD/ : { *(*) }
}
