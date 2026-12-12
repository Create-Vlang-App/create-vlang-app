module create_vlang_app_core

import os

fn test_parse_and_merge_vmod() {
	a := parse_vmod("Module {\n\tname: 'a'\n\tversion: '0.1.0'\n\tdependencies: ['x']\n}\n")
	b := parse_vmod("Module {\n\tname: 'b'\n\tdependencies: ['y', 'x']\n}\n")
	m := merge_vmod(a, b)
	assert m.name == 'b'
	assert 'x' in m.dependencies
	assert 'y' in m.dependencies
	out := render_vmod(m)
	assert out.contains("name: 'b'")
}

fn test_sanitize_vmod_name_hyphens_uppercase_and_trimming() {
	assert sanitize_vmod_name('my-app') == 'my_app'
	assert sanitize_vmod_name('My-Vulpi-Desktop') == 'my_vulpi_desktop'
	assert sanitize_vmod_name('  --My.Cool App--  ') == 'my_cool_app'
	assert sanitize_vmod_name('already_valid_01') == 'already_valid_01'
	assert sanitize_vmod_name('2fast-app') == 'app_2fast_app'
	assert sanitize_vmod_name('---') == ''
	assert sanitize_vmod_name('') == ''
}

fn test_project_name_from_dir_paths() {
	assert project_name_from_dir('My-Desktop-App') == 'my_desktop_app'
	assert project_name_from_dir('/tmp/workspace/Vulpi-Notes/') == 'vulpi_notes'
	assert project_name_from_dir('/') == ''
}

fn test_parse_vmod_preserves_fields_and_multiline_deps() {
	raw := '// header comment\nModule {\n\tname: "vulpi_app"\n\tdescription: \'App name: Vulpi\\\'s Starter\'\n\tversion: \'0.2.0\'\n\tlicense: \'MIT\'\n\trepo_url: \'https://github.com/example/vulpi-app\'\n\tdependencies: [\n\t\t\'https://github.com/vulpi-apps/vulpi@v0.13.0\',\n\t\t\'https://github.com/vlang-science/vsl@v0.2.0-beta.7\',\n\t]\n\tsubdirs: [\'src\']\n\tcapabilities: [\'os.info\', \'fs.read\']\n}\n'
	parsed := parse_vmod(raw)
	assert parsed.name == 'vulpi_app'
	assert parsed.description == "App name: Vulpi's Starter"
	assert parsed.version == '0.2.0'
	assert parsed.license == 'MIT'
	assert parsed.repo_url == 'https://github.com/example/vulpi-app'
	assert parsed.dependencies == [
		'https://github.com/vulpi-apps/vulpi@v0.13.0',
		'https://github.com/vlang-science/vsl@v0.2.0-beta.7',
	]
	assert parsed.subdirs == ['src']
	assert parsed.capabilities == ['os.info', 'fs.read']

	rendered := render_vmod(parsed)
	reparsed := parse_vmod(rendered)
	assert reparsed == parsed
}

fn test_merge_vmod_files_for_project_substitutes_name_and_merges_layers() {
	tmp := os.join_path(os.temp_dir(), 'cva-vmod-merge-test')
	os.rmdir_all(tmp) or {}
	os.mkdir_all(tmp)!
	defer {
		os.rmdir_all(tmp) or {}
	}

	base_path := os.join_path(tmp, 'base.mod')
	addon1_path := os.join_path(tmp, 'addon1.mod')
	addon2_path := os.join_path(tmp, 'addon2.mod')
	dest_path := os.join_path(tmp, 'out.mod')

	os.write_file(base_path, "Module {\n\tname: 'vulpi_app'\n\tdescription: 'Desktop app'\n\tversion: '0.1.0'\n\tlicense: 'MIT'\n\tdependencies: ['https://github.com/vulpi-apps/vulpi@v0.13.0']\n\tcapabilities: ['os.info']\n}\n")!
	os.write_file(addon1_path, "Module {\n\tname: 'addon_storage'\n\tdependencies: ['https://github.com/vulpi-apps/vulpi@v0.13.0', 'https://github.com/example/extra@v0.1.0']\n\tcapabilities: ['fs.read', 'os.info']\n}\n")!
	os.write_file(addon2_path, "Module {\n\trepo_url: 'https://github.com/example/my-app'\n\tsubdirs: ['src']\n}\n")!

	merge_vmod_files_for_project([base_path, addon1_path, addon2_path], dest_path, 'My-Awesome-App')!
	out := os.read_file(dest_path)!
	parsed := parse_vmod(out)

	assert parsed.name == 'my_awesome_app'
	assert parsed.description == 'Desktop app'
	assert parsed.version == '0.1.0'
	assert parsed.license == 'MIT'
	assert parsed.repo_url == 'https://github.com/example/my-app'
	assert parsed.dependencies == [
		'https://github.com/vulpi-apps/vulpi@v0.13.0',
		'https://github.com/example/extra@v0.1.0',
	]
	assert parsed.subdirs == ['src']
	assert parsed.capabilities == ['os.info', 'fs.read']
}

fn test_merge_vmod_files_for_project_falls_back_when_project_name_empty() {
	tmp := os.join_path(os.temp_dir(), 'cva-vmod-fallback-test')
	os.rmdir_all(tmp) or {}
	os.mkdir_all(tmp)!
	defer {
		os.rmdir_all(tmp) or {}
	}

	base_path := os.join_path(tmp, 'base.mod')
	dest_path := os.join_path(tmp, 'out.mod')
	os.write_file(base_path, "Module {\n\tname: 'starter_app'\n\tversion: '0.1.0'\n\tdependencies: []\n}\n")!

	merge_vmod_files_for_project([base_path], dest_path, '---')!
	parsed := parse_vmod(os.read_file(dest_path)!)
	assert parsed.name == 'starter_app'
}
