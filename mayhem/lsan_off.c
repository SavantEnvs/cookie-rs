/* Build-time switch-off of LeakSanitizer (ASan, UBSan and coverage stay on); linked by mayhem/build.sh. */
int __lsan_is_turned_off(void) { return 1; }
