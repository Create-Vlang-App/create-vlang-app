module create_vlang_app_core

import os

fn test_scaffold_from_file() {
	src := os.join_path(os.temp_dir(), 'cva-scaffold-src')
	dst := os.join_path(os.temp_dir(), 'cva-scaffold-dst')
	os.rmdir_all(src) or {}
	os.rmdir_all(dst) or {}
	defer {
		os.rmdir_all(src) or {}
		os.rmdir_all(dst) or {}
	}
	os.mkdir_all(src) or {}
	os.write_file(os.join_path(src, 'hello.txt'), 'world') or {}
	os.write_file(os.join_path(src, 'v.mod'), "Module {\n\tname: 'demo'\n\tversion: '0.0.1'\n\tdependencies: []\n}\n") or {}
	opts := ScaffoldOptions{
		project_dir:   dst
		template_spec: 'file://${src}'
		no_install:    true
		skip_git:      true
		cache:         default_cache_options()
	}
	scaffold(opts) or { panic(err) }
	assert os.read_file(os.join_path(dst, 'hello.txt')) or { '' } == 'world'
	assert os.exists(os.join_path(dst, 'v.mod'))
	vmod := parse_vmod(os.read_file(os.join_path(dst, 'v.mod'))!)
	assert vmod.name == 'cva_scaffold_dst'
	assert vmod.version == '0.0.1'
}

fn test_scaffold_vulpi_template_sanitizes_name_and_preserves_metadata() {
	root := os.join_path(os.temp_dir(), 'cva-vulpi-scaffold-test')
	src := os.join_path(root, 'vulpi-tmpl')
	dst := os.join_path(root, 'My-Vulpi-Desktop')
	os.rmdir_all(root) or {}
	defer {
		os.rmdir_all(root) or {}
	}
	os.mkdir_all(src)!
	src_vmod := "Module {\n\tname: 'vulpi_app'\n\tdescription: 'Desktop app starter using Vulpi'\n\tversion: '0.1.0'\n\tlicense: 'MIT'\n\tdependencies: ['https://github.com/vulpi-apps/vulpi@v0.13.0']\n}\n"
	os.write_file(os.join_path(src, 'v.mod'), src_vmod)!
	os.write_file(os.join_path(src, 'vulpi.config.json'), '{"distDir":"dist","capabilities":["os.info"]}\n')!

	scaffold(ScaffoldOptions{
		project_dir:   dst
		template_spec: 'file://${src}'
		no_install:    true
		skip_git:      true
		cache:         default_cache_options()
	})!

	dst_vmod := parse_vmod(os.read_file(os.join_path(dst, 'v.mod'))!)
	assert dst_vmod.name == 'my_vulpi_desktop'
	assert dst_vmod.description == 'Desktop app starter using Vulpi'
	assert dst_vmod.version == '0.1.0'
	assert dst_vmod.license == 'MIT'
	assert dst_vmod.dependencies == ['https://github.com/vulpi-apps/vulpi@v0.13.0']
	// Ensure source template v.mod was never mutated (even under hardlinks)
	assert parse_vmod(os.read_file(os.join_path(src, 'v.mod'))!).name == 'vulpi_app'
	assert os.exists(os.join_path(dst, 'vulpi.config.json'))
}

fn test_scaffold_multilayer_addons_preserve_project_name_and_merge_deps() {
	root := os.join_path(os.temp_dir(), 'cva-multilayer-vmod-test')
	base := os.join_path(root, 'base')
	addon1 := os.join_path(root, 'addon1')
	addon2 := os.join_path(root, 'addon2')
	dst := os.join_path(root, 'Acme-Notes-App')
	os.rmdir_all(root) or {}
	defer {
		os.rmdir_all(root) or {}
	}
	os.mkdir_all(base)!
	os.mkdir_all(addon1)!
	os.mkdir_all(addon2)!

	os.write_file(os.join_path(base, 'v.mod'), "Module {\n\tname: 'vulpi_app'\n\tdescription: 'Base desktop app'\n\tversion: '0.1.0'\n\tlicense: 'MIT'\n\tdependencies: ['https://github.com/vulpi-apps/vulpi@v0.13.0']\n\tcapabilities: ['os.info']\n}\n")!
	os.write_file(os.join_path(addon1, 'v.mod'), "Module {\n\tname: 'storage_addon'\n\tdependencies: ['https://github.com/vulpi-apps/vulpi@v0.13.0', 'https://github.com/example/sqlite@v0.2.0']\n\tcapabilities: ['fs.read', 'os.info']\n}\n")!
	os.write_file(os.join_path(addon2, 'v.mod'), "Module {\n\tname: 'ci_addon'\n\tsubdirs: ['src']\n}\n")!

	scaffold(ScaffoldOptions{
		project_dir:   dst
		template_spec: 'file://${base}'
		addon_specs:   ['file://${addon1}', 'file://${addon2}']
		no_install:    true
		skip_git:      true
		cache:         default_cache_options()
	})!

	dst_vmod := parse_vmod(os.read_file(os.join_path(dst, 'v.mod'))!)
	assert dst_vmod.name == 'acme_notes_app'
	assert dst_vmod.description == 'Base desktop app'
	assert dst_vmod.version == '0.1.0'
	assert dst_vmod.license == 'MIT'
	assert dst_vmod.dependencies == [
		'https://github.com/vulpi-apps/vulpi@v0.13.0',
		'https://github.com/example/sqlite@v0.2.0',
	]
	assert dst_vmod.capabilities == ['os.info', 'fs.read']
	assert dst_vmod.subdirs == ['src']
}

fn test_scaffold_without_vmod_remains_compatible() {
	root := os.join_path(os.temp_dir(), 'cva-no-vmod-test')
	src := os.join_path(root, 'plain-tmpl')
	dst := os.join_path(root, 'Plain-Target')
	os.rmdir_all(root) or {}
	defer {
		os.rmdir_all(root) or {}
	}
	os.mkdir_all(src)!
	os.write_file(os.join_path(src, 'README.md'), '# plain\n')!

	scaffold(ScaffoldOptions{
		project_dir:   dst
		template_spec: 'file://${src}'
		no_install:    true
		skip_git:      true
		cache:         default_cache_options()
	})!

	assert os.exists(os.join_path(dst, 'README.md'))
	assert !os.exists(os.join_path(dst, 'v.mod'))
}
