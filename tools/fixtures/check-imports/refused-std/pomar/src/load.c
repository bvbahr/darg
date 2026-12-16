/* A stand-in for the pinned pomar's loader: only its prelude table, in the shape tools/check-imports.py reads. */
void load_prelude(void) {
	static const struct { const char *file, *name; u32 *mod; } prelude[] = {
		{"core", "std_core", &prelude_core_mod},
	};
}
