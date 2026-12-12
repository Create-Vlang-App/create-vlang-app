module main

import os
import x.json2

fn test_help_and_version_smoke() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	os.execute('make -C "${repo}" build')
	h := os.execute('"${bin}" --help')
	assert h.exit_code == 0
	assert h.output.contains('create-vlang-app')
	v := os.execute('"${bin}" --version')
	assert v.exit_code == 0
}

fn test_scaffold_file_url() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-file')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install')
	assert res.exit_code == 0, res.output
	assert os.exists(os.join_path(dst, 'v.mod'))
}

fn test_scaffold_via_slug() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-slug')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template minimal --addons github-setup --fixture --no-interactive --force --no-install')
	assert res.exit_code == 0, res.output
	assert os.exists(os.join_path(dst, 'v.mod'))
	assert os.exists(os.join_path(dst, 'src/addon.v'))
}

fn test_skip_install_alias() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	h := os.execute('"${bin}" --help')
	assert h.exit_code == 0
	assert h.output.contains('--skip-install')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-skip-install')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --skip-install')
	assert res.exit_code == 0, res.output
	assert os.exists(os.join_path(dst, 'v.mod'))
}

fn test_help_shows_examples() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	h := os.execute('"${bin}" --help')
	assert h.exit_code == 0
	assert h.output.contains('Examples:')
	assert h.output.contains('--template web-server --addons github-setup')
	assert h.output.contains('create-awesome-vlang-app my-app')
	assert h.output.contains('install.sh')
}

fn test_list_json_output() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	t := os.execute('"${bin}" --list-templates --json --fixture --no-interactive')
	assert t.exit_code == 0, t.output
	templates := json2.decode[[]string](t.output.trim_space(), json2.DecoderOptions{}) or {
		assert false, 'templates output is not a JSON array: ${t.output}'
		return
	}
	assert 'minimal' in templates
	a := os.execute('"${bin}" --list-addons --json --fixture --no-interactive')
	assert a.exit_code == 0, a.output
	addons := json2.decode[[]string](a.output.trim_space(), json2.DecoderOptions{}) or {
		assert false, 'addons output is not a JSON array: ${a.output}'
		return
	}
	assert 'github-setup' in addons
	b := os.execute('"${bin}" --list-templates --list-addons --json --fixture --no-interactive')
	assert b.exit_code == 0, b.output
	both := json2.decode[map[string][]string](b.output.trim_space(), json2.DecoderOptions{}) or {
		assert false, 'combined output is not a JSON object: ${b.output}'
		return
	}
	assert 'minimal' in both['templates']
	assert 'github-setup' in both['addons']
}

fn test_list_templates_category_filter() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	ok := os.execute('"${bin}" --list-templates --category web --fixture --no-interactive')
	assert ok.exit_code == 0, ok.output
	assert ok.output.contains('web-server')
	assert !ok.output.contains('minimal')
	j := os.execute('"${bin}" --list-templates --category web --json --fixture --no-interactive')
	assert j.exit_code == 0, j.output
	filtered := json2.decode[[]string](j.output.trim_space(), json2.DecoderOptions{}) or {
		assert false, 'filtered output is not a JSON array: ${j.output}'
		return
	}
	assert filtered == ['web-server']
	bad := os.execute('"${bin}" --list-templates --category nope --fixture --no-interactive')
	assert bad.exit_code == 1
	assert bad.output.contains('no templates found')
}

fn test_v_version_check_missing_toolchain() {
	if os.user_os() == 'windows' {
		return
	}
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-vcheck')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('env PATH=/usr/bin:/bin "${bin}" "${dst}" --template minimal --fixture --no-interactive')
	assert res.exit_code == 1, res.output
	assert res.output.contains('V toolchain not found')
	// No pinned compiler: the error must point at upstream master + install docs.
	assert res.output.contains('github.com/vlang/v')
}

fn test_set_overrides_happy_path() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-set')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install --set theme=dark --set title=hello')
	assert res.exit_code == 0, res.output
	cfg := os.read_file(os.join_path(dst, 'cva.config.json')) or {
		assert false, 'cva.config.json not written'
		return
	}
	assert cfg.contains('"theme": "dark"')
	assert cfg.contains('"title": "hello"')
}

fn test_set_override_malformed_errors() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-set-bad')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install --set novalue')
	assert res.exit_code == 2, res.output
	assert res.output.contains('invalid --set')
}

fn test_config_path_overlay_precedence() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	cfg := os.join_path(os.temp_dir(), 'cva-cli-int-base.json')
	os.write_file(cfg, '{"base":"keep","theme":"light","addons":["a"]}') or {}
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-config')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install --config "${cfg}" --set theme=dark')
	assert res.exit_code == 0, res.output
	out := os.read_file(os.join_path(dst, 'cva.config.json')) or {
		assert false, 'cva.config.json not written'
		return
	}
	assert out.contains('"base"')
	assert out.contains('"theme"')
	assert out.contains('dark')
	assert !out.contains('light')
}

fn test_config_path_missing_errors() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-config-bad')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install --config /nonexistent-cva.json')
	assert res.exit_code == 2, res.output
	assert res.output.contains('config file not found')
}

fn test_config_path_invalid_json_errors() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	cfg := os.join_path(os.temp_dir(), 'cva-cli-int-bad.json')
	os.write_file(cfg, 'not json') or {}
	dst := os.join_path(os.temp_dir(), 'cva-cli-int-config-invalid')
	os.rmdir_all(dst) or {}
	res :=
		os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install --config "${cfg}"')
	assert res.exit_code == 2, res.output
	assert res.output.contains('invalid config file')
}

fn test_scaffold_sets_vmod_name_from_project_dir() {
	repo := os.dir(os.dir(os.dir(@FILE)))
	bin := os.join_path(repo, 'create-vlang-app')
	src := os.join_path(repo, 'modules/create_vlang_app_core/testdata/layers/base')
	dst := os.join_path(os.temp_dir(), 'My-Vulpi-CLI-App')
	os.rmdir_all(dst) or {}
	defer {
		os.rmdir_all(dst) or {}
	}
	res := os.execute('"${bin}" "${dst}" --template file://${src} --no-interactive --force --no-install')
	assert res.exit_code == 0, res.output
	vmod := os.read_file(os.join_path(dst, 'v.mod')) or {
		assert false, 'v.mod missing'
		return
	}
	assert vmod.contains("name: 'my_vulpi_cli_app'"), vmod
	assert vmod.contains("version: '0.1.0'"), vmod
	assert vmod.contains("license: 'MIT'"), vmod
}
