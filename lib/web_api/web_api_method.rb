# frozen_string_literal: true

# Encapsulates a single configured WebApi endpoint and executes HTTP requests.
class WebApiMethod
  # Raised when an HTTP response returns a non-2xx status code.
  class ResponseError < ::RuntimeError
    OK = 200..299

    attr_reader :code, :body

    def initialize(message, code: nil, body: nil)
      super(message)
      @code = code
      @body = body
    end

    def self.verify!(response)
      code = response.code.to_i
      body = response.body
      return body if OK.cover?(code)

      raise new(response.message, code:, body:)
    end
  end

  # Raised when a request specifies an unsupported HTTP verb.
  class UnsupportedMethodError < ::RuntimeError
  end

  # :reek:LongParameterList
  # rubocop:disable-next Metrics/ParameterLists
  def initialize(target, type, data, header, dumper, parser, &block)
    @target = target
    @defaults = { type:, data:, header:, dumper:, parser: }
    @block = block
  end

  # :reek:LongParameterList
  # rubocop:disable-next Metrics/ParameterLists
  def run(extension, type, data, header, dumper, parser, &)
    opts = merge_options(type:, data:, header:, dumper:, parser:)
    req = build_request(extension, opts, &)
    body, content_type = req.perform
    parse_body(body, content_type, opts[:parser])
  end

  private

  # :reek:UtilityFunction
  def parse_body(body, content_type, parser)
    callable = parser.is_a?(Hash) ? parser[content_type] : parser
    callable && callable != :none ? callable.call(body) : body
  end

  # :reek:ControlParameter
  def build_request(extension, opts, &block)
    req = Request.new(@target + extension, opts)
    req.prepare
    (block || @block)&.call(req.data_struct)
    req
  end

  def merge_options(opts)
    @defaults.merge(
      opts.slice(:type, :dumper, :parser).compact,
      data: @defaults[:data].merge(opts[:data]),
      header: @defaults[:header].merge(opts[:header])
    )
  end
end

# Prepares and executes an HTTP request for WebApiMethod.
# rubocop:disable-next Style/ClassAndModuleChildren, Style/OneClassPerFile
class WebApiMethod::Request
  NO_BODY_METHODS = %i[get delete head copy move options trace].freeze
  BODY_METHODS = %i[post put patch lock unlock mkcol propfind proppatch].freeze

  attr_reader :data_struct

  def initialize(url, opts)
    @data_struct = CRStruct::Open.new
    @data_struct.url = url
    @data_struct.type = opts[:type]
    @data_struct.data = opts[:data]
    @data_struct.header = opts[:header]
    @data_struct.dumper = opts[:dumper]
  end

  def perform
    response = http_response
    body = WebApiMethod::ResponseError.verify!(response)
    [body, content_type(response)]
  end

  def prepare
    uri = URI.parse(@data_struct.url)
    request_uri, payload = encode_request(uri)
    assign_uri(uri, request_uri, payload)
  end

  private

  def assign_uri(uri, request_uri, payload)
    @data_struct.scheme = uri.scheme
    @data_struct.host = uri.host
    @data_struct.port = uri.port
    @data_struct.uri = request_uri
    @data_struct.payload = payload
  end

  def http_response
    type = @data_struct.type
    return dispatch_no_body(type) if NO_BODY_METHODS.include?(type)
    return dispatch_body(type) if BODY_METHODS.include?(type)

    raise WebApiMethod::UnsupportedMethodError,
          "Method type #{type}(#{type.class}) not supported by WebApi."
  end

  # :reek:UtilityFunction
  def content_type(response)
    response['content-type'].to_s.sub(/;.*$/, '')
  end

  def dispatch_no_body(type)
    net_http.public_send(type, @data_struct.uri, @data_struct.header)
  end

  def dispatch_body(type)
    net_http.public_send(
      type, @data_struct.uri, @data_struct.payload, @data_struct.header
    )
  end

  def net_http
    http = Net::HTTP.new(@data_struct.host, @data_struct.port)
    http.use_ssl = @data_struct.scheme == 'https'
    http
  end

  def encode_request(uri)
    req_uri = uri.request_uri
    data = @data_struct.data
    return [req_uri, ''] if data.empty?
    return [req_uri, dump_payload(data)] if body_method?

    append_query(uri, req_uri, query_string(data))
  end

  def body_method?
    BODY_METHODS.include?(@data_struct.type)
  end

  # :reek:UtilityFunction
  def append_query(uri, req_uri, payload)
    sep = uri.query ? '&' : '?'
    ["#{req_uri}#{sep}#{payload}", payload]
  end

  def dump_payload(data)
    dumper = @data_struct.dumper
    dumper && dumper != :none ? dumper.call(data) : query_string(data)
  end

  def query_string(value)
    case value
    when Array
      value.reject(&:empty?).map { query_string(it) }.join('&')
    when Hash
      value.map { |key, val| "#{key}=#{escape(val)}" }.join('&')
    else
      value.to_s
    end
  end

  # Escapes value's string representation for query string use.
  # :reek:UtilityFunction
  def escape(value)
    # Contraction of ERB#url_encode method
    value.to_s.b.gsub(/[^\w\-.~]/n) do |char|
      format('%%%<byte>02X', byte: char.unpack1('C'))
    end
  end
end

WebApiMethod.private_constant :Request
