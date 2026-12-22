# frozen_string_literal: true

# Client for building and invoking HTTP endpoints with shared defaults.
class WebApi
  DEFAULT_DUMPER = ->(data) { JSON.dump(data) }
  DEFAULT_PARSERS = {
    'application/json' => ->(body) { JSON.parse(body) },
    'text/csv' => ->(body) { CSV.parse(body) },
    'text/html' => ->(body) { Nokogiri::HTML.parse(body) }
  }.tap { it.default = :none }.freeze

  BASE_DEFAULTS = {
    type: :get,
    data: {}.freeze,
    header: {}.freeze,
    dumper: DEFAULT_DUMPER,
    parser: DEFAULT_PARSERS,
    verify_ssl: true,
    timeout: nil
  }.freeze

  OPTION_KEYS = BASE_DEFAULTS.keys.freeze
  PROTOCOL_METHOD_RE = /\A(?:
    to_|deconstruct|marshal_|
    (?:_dump|_load|coerce|encode_with|init_with)\z
  )/x

  # :reek:Attribute
  attr_accessor :strict

  def freeze
    @defaults.values_at(:data, :header).each(&:freeze)
    @defaults.freeze
    @webmethods.freeze
    super
  end

  def inspect
    base = @defaults[:base].sub(%r{://[^/@]+@}, '://[REDACTED]@')
    "#<#{self.class} base=#{base.inspect} endpoints=#{@webmethods.keys}>"
  end

  def initialize(base = '', **opts, &block)
    clean = validate_options(opts).compact
    @defaults = BASE_DEFAULTS.merge(
      clean, base:, data: (clean[:data] || {}).dup,
             header: (clean[:header] || {}).dup
    )
    @block = block
    @strict = true
    @webmethods = {}
  end

  def method_missing(symbol, extension = '', **opts, &)
    registered = @webmethods.key?(symbol)
    super unless registered || dynamic_endpoint?(symbol)
    extension, call_opts = normalize_call(extension, opts)
    add(symbol) unless registered
    @webmethods[symbol].run(extension, call_opts, &)
  end

  # :reek:BooleanParameter
  def respond_to_missing?(symbol, include_private = false)
    @webmethods.key?(symbol) || dynamic_endpoint?(symbol) || super
  end

  # :reek:ControlParameter
  def add(method, target = method.to_s, **opts, &block)
    raise FrozenError, "can't modify frozen #{inspect}" if frozen?

    name = validate_name(method)
    merged = merge_defaults(validate_options(opts))
    hook = block || @block
    @webmethods[name] = WebApiMethod.new(
      @defaults[:base] + target, merged, &hook
    )
  end

  private

  # :reek:UtilityFunction
  def validate_options(opts)
    unknown = (opts.keys - OPTION_KEYS).join(', ')
    raise ArgumentError, "unknown keywords: #{unknown}" unless unknown.empty?

    opts
  end

  def dynamic_endpoint?(symbol)
    return false if @strict || self.class.private_method_defined?(symbol)

    name = symbol.name
    /\A[a-zA-Z_]\w*\z/.match?(name) && !PROTOCOL_METHOD_RE.match?(name)
  end

  def normalize_call(extension, opts)
    validated = validate_options(opts)
    return [extension, validated] if extension.is_a?(String)
    raise ArgumentError, 'ambiguous data arguments' if validated.key?(:data)

    ['', validated.merge(data: extension)]
  end

  def merge_defaults(opts)
    @defaults.slice(*OPTION_KEYS).merge(
      opts.slice(:type, :dumper, :parser, :verify_ssl, :timeout).compact,
      data: @defaults[:data].merge(opts[:data] || {}),
      header: @defaults[:header].merge(opts[:header] || {})
    )
  end

  def validate_name(method)
    name = method.to_sym
    return name unless self.class.method_defined?(name)

    raise ArgumentError, "cannot shadow existing method: #{name}"
  end

  def initialize_copy(_other)
    super
    @defaults = @defaults.merge(
      data: @defaults[:data].dup, header: @defaults[:header].dup
    )
    @webmethods = @webmethods.dup
  end

  # :reek:ControlParameter
  def initialize_clone(other, freeze: nil)
    super
    self.freeze if freeze || (freeze != false && other.frozen?)
  end
end
