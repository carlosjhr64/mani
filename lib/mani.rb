# frozen_string_literal: true

## Standard libraries:
require 'English'
require 'tmpdir'
autoload :CSV,        'csv'
autoload :Date,       'date'
autoload :Digest,     'digest'
autoload :ERB,        'erb'
autoload :Etc,        'etc'
autoload :FileUtils,  'fileutils'
autoload :Find,       'find'
autoload :JSON,       'json'
autoload :Prism,      'prism'
autoload :RbConfig,   'rbconfig'
autoload :Shellwords, 'shellwords'
autoload :Zlib,       'zlib'

## Third-party gems:
require 'colorize'
autoload :HelpParser, 'help_parser'
autoload :Neuronet,   'neuronet'
autoload :RBON,       'rbon'
autoload :WebApi,     'web_api'

String.disable_colorization = true unless $stdout.tty? &&
                                          ENV['NO_COLOR'].to_s.empty? &&
                                          ENV['TERM'] != 'dumb'

# The Mani module is the main namespace for the Mani application.
module Mani
  ROOT = File.expand_path('..', __dir__)
  VERSION = '0.0.261201' # Must match .version
  CUSTOM = '.mani'
  autoload :Run,       File.join(__dir__, 'mani/run')
  autoload :Sysexits,  File.join(__dir__, 'mani/sysexits')
  autoload :Utilities, File.join(__dir__, 'mani/utilities')
  # autoload 'mani/mani_refinements'
  autoload :ManiRefinements,
           File.join(__dir__, 'mani/mani_refinements')

  def self.xdg_dir(env_var, default_base)
    base = ENV.fetch(env_var, '')
    base = File.expand_path(default_base) if base.empty?
    File.join(base, 'mani')
  end

  def self.cache_path
    env = ENV.fetch('MANI_CACHE', '')
    return env unless env.empty?

    xdg = xdg_dir('XDG_CACHE_HOME', '~/.cache')
    [xdg, File.join(ROOT, '.cache')].find { Dir.exist?(it) } || xdg
  end

  CACHE = cache_path

  def self.symbols_path
    env = ENV.fetch('MANI_SYMBOLS', '')
    return env unless env.empty?

    xdg = File.join(xdg_dir('XDG_CONFIG_HOME', '~/.config'), 'SYMBOLS.rbon')
    [xdg, File.join(CACHE, '.SYMBOLS.rbon')].find { File.file?(it) } ||
      bootstrap_symbols(xdg)
  end

  def self.bootstrap_symbols(dest)
    src = File.join(ROOT, 'data', 'SYMBOLS.rbon')
    raise "NOINPUT: Missing template #{src}" unless File.file?(src)

    FileUtils.mkdir_p(File.dirname(dest))
    FileUtils.cp(src, dest)
    dest
  end
end
