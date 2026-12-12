module create_vlang_app_core

import os

// VModMeta holds parsed metadata from a V `v.mod` manifest.
pub struct VModMeta {
pub mut:
	name         string
	description  string
	version      string
	license      string
	repo_url     string
	dependencies []string
	subdirs      []string
	capabilities []string
}

// sanitize_vmod_name derives a valid V module identifier (`[a-z0-9_]+`) from
// a directory or project name by lowercasing, replacing non-alphanumeric
// characters with `_`, collapsing repeated underscores, and trimming leading or
// trailing underscores. Returns `''` if no alphanumeric characters remain.
pub fn sanitize_vmod_name(raw string) string {
	lower := raw.trim_space().to_lower()
	mut buf := []u8{cap: lower.len}
	mut prev_underscore := false
	for b in lower.bytes() {
		if (b >= `a` && b <= `z`) || (b >= `0` && b <= `9`) {
			buf << b
			prev_underscore = false
		} else if !prev_underscore {
			buf << `_`
			prev_underscore = true
		}
	}
	out := buf.bytestr().trim('_')
	if out == '' {
		return ''
	}
	if out[0] >= `0` && out[0] <= `9` {
		return 'app_${out}'
	}
	return out
}

// project_name_from_dir derives a sanitized V module identifier from the
// basename of `project_dir`, resolving `.` and `..` via `os.abs_path`.
pub fn project_name_from_dir(project_dir string) string {
	trimmed := project_dir.trim_right('/\\')
	if trimmed == '' {
		return ''
	}
	mut base := os.base(trimmed)
	if base == '.' || base == '..' {
		abs := os.abs_path(project_dir).trim_right('/\\')
		base = os.base(abs)
	}
	return sanitize_vmod_name(base)
}

// parse_vmod parses a `v.mod` file's text into a `VModMeta` struct.
pub fn parse_vmod(text string) VModMeta {
	mut m := VModMeta{}
	m.name = capture_field(text, 'name')
	m.description = capture_field(text, 'description')
	m.version = capture_field(text, 'version')
	m.license = capture_field(text, 'license')
	m.repo_url = capture_field(text, 'repo_url')
	m.dependencies = capture_list(text, 'dependencies')
	m.subdirs = capture_list(text, 'subdirs')
	m.capabilities = capture_list(text, 'capabilities')
	return m
}

fn capture_field(text string, field string) string {
	needle := field + ':'
	for line in text.split_into_lines() {
		trimmed := line.trim_space()
		if trimmed.starts_with('//') || !trimmed.starts_with(needle) {
			continue
		}
		rest := trimmed[needle.len..].trim_space()
		if rest.len >= 2 && (rest[0] == `'` || rest[0] == `"`) {
			quote := rest[0]
			mut i := 1
			mut out := []u8{}
			for i < rest.len {
				if rest[i] == `\\` && i + 1 < rest.len {
					out << rest[i + 1]
					i += 2
					continue
				}
				if rest[i] == quote {
					return out.bytestr()
				}
				out << rest[i]
				i++
			}
		}
	}
	return ''
}

fn capture_list(text string, field string) []string {
	needle := field + ':'
	mut collecting := false
	mut buf := []string{}
	for line in text.split_into_lines() {
		trimmed := line.trim_space()
		if trimmed.starts_with('//') {
			continue
		}
		if !collecting {
			if !trimmed.starts_with(needle) {
				continue
			}
			rest := trimmed[needle.len..].trim_space()
			ob := rest.index('[') or { return [] }
			after_ob := rest[ob + 1..]
			if cb := after_ob.index(']') {
				buf << after_ob[..cb]
				break
			}
			buf << after_ob
			collecting = true
		} else {
			if cb := trimmed.index(']') {
				buf << trimmed[..cb]
				break
			}
			buf << trimmed
		}
	}
	if buf.len == 0 {
		return []
	}
	inner := buf.join(',')
	mut items := []string{}
	for part in inner.split(',') {
		p := extract_list_item(part)
		if p != '' {
			items << p
		}
	}
	return items
}

fn extract_list_item(raw string) string {
	s := raw.trim_space()
	if s == '' || s.starts_with('//') {
		return ''
	}
	if s.len >= 2 && (s[0] == `'` || s[0] == `"`) {
		quote := s[0]
		mut i := 1
		mut out := []u8{}
		for i < s.len {
			if s[i] == `\\` && i + 1 < s.len {
				out << s[i + 1]
				i += 2
				continue
			}
			if s[i] == quote {
				return out.bytestr()
			}
			out << s[i]
			i++
		}
	}
	return s.trim('\'"')
}

fn dedup_append(base []string, overlay []string) []string {
	mut seen := map[string]bool{}
	mut out := []string{}
	for item in base {
		if item != '' && !seen[item] {
			seen[item] = true
			out << item
		}
	}
	for item in overlay {
		if item != '' && !seen[item] {
			seen[item] = true
			out << item
		}
	}
	return out
}

// merge_vmod merges `overlay` onto `base`, overriding non-empty scalar fields
// and deduplicating list fields while preserving order.
pub fn merge_vmod(base VModMeta, overlay VModMeta) VModMeta {
	mut out := base
	if overlay.name != '' {
		out.name = overlay.name
	}
	if overlay.description != '' {
		out.description = overlay.description
	}
	if overlay.version != '' {
		out.version = overlay.version
	}
	if overlay.license != '' {
		out.license = overlay.license
	}
	if overlay.repo_url != '' {
		out.repo_url = overlay.repo_url
	}
	out.dependencies = dedup_append(base.dependencies, overlay.dependencies)
	out.subdirs = dedup_append(base.subdirs, overlay.subdirs)
	out.capabilities = dedup_append(base.capabilities, overlay.capabilities)
	return out
}

fn escape_vmod_str(s string) string {
	return s.replace("'", "\\'")
}

fn format_vmod_list(items []string) string {
	if items.len == 0 {
		return '[]'
	}
	quoted := items.map("'" + escape_vmod_str(it) + "'")
	return '[${quoted.join(', ')}]'
}

// render_vmod formats a `VModMeta` struct as canonical `v.mod` content.
pub fn render_vmod(m VModMeta) string {
	mut lines := [
		'Module {',
		"\tname: '${escape_vmod_str(m.name)}'",
		"\tdescription: '${escape_vmod_str(m.description)}'",
		"\tversion: '${escape_vmod_str(m.version)}'",
		"\tlicense: '${escape_vmod_str(m.license)}'",
	]
	if m.repo_url != '' {
		lines << "\trepo_url: '${escape_vmod_str(m.repo_url)}'"
	}
	lines << '\tdependencies: ${format_vmod_list(m.dependencies)}'
	if m.subdirs.len > 0 {
		lines << '\tsubdirs: ${format_vmod_list(m.subdirs)}'
	}
	if m.capabilities.len > 0 {
		lines << '\tcapabilities: ${format_vmod_list(m.capabilities)}'
	}
	lines << '}'
	return lines.join('\n') + '\n'
}

// merge_vmod_files merges `paths` in layer order and writes the resulting
// `v.mod` to `dest`.
pub fn merge_vmod_files(paths []string, dest string) ! {
	merge_vmod_files_for_project(paths, dest, '')!
}

// merge_vmod_files_for_project merges `paths` in layer order and writes the
// resulting `v.mod` to `dest`, overriding `name` with the sanitized
// `project_name` when non-empty.
pub fn merge_vmod_files_for_project(paths []string, dest string, project_name string) ! {
	mut acc := VModMeta{}
	for p in paths {
		if !os.exists(p) {
			continue
		}
		text := os.read_file(p) or { continue }
		acc = merge_vmod(acc, parse_vmod(text))
	}
	if project_name != '' {
		sanitized := sanitize_vmod_name(project_name)
		if sanitized != '' {
			acc.name = sanitized
		}
	}
	if acc.name == '' {
		acc.name = 'app'
	}
	// Remove any hardlinked destination file before writing so source caches are never mutated.
	os.rm(dest) or {}
	os.write_file(dest, render_vmod(acc)) or {
		return error(new_error(code_install, 'write v.mod failed').msg())
	}
}
