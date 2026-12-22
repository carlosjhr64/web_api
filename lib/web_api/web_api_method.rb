# frozen_string_literal: true

# Encapsulates a single configured WebApi endpoint and executes HTTP requests.
class WebApiMethod
  # Raised when an HTTP response returns a non-2xx status code.
  class ResponseError < ::RuntimeError
    OK = 200..299

    attr_reader :code, :body, :response

    def initialize(message, response: nil, body: response&.body)
      super(message)
      @response = response
      @code = response&.code&.to_i
      @body = body
    end

    def self.verify!(response, body = response.body)
      return body if OK.cover?(response.code.to_i)

      raise new(response.message, response:, body:)
    end
  end

  # Raised when a request specifies an unsupported HTTP verb.
  class UnsupportedMethodError < ::RuntimeError
  end

  def initialize(target, opts, &block)
    @target = target
    @defaults = opts
    @block = block
  end

  def inspect
    target = @target.sub(%r{://[^/@]+@}, '://[REDACTED]@')
    "#<#{self.class} target=#{target.inspect}>"
  end

  def run(extension, opts = {}, &)
    merged = merge_options(opts)
    req = build_request(extension, merged, &)
    body, content_type = req.perform
    parse_body(body, content_type, merged[:parser])
  end

  private

  # :reek:ControlParameter
  def build_request(extension, opts, &block)
    req = Request.new(@target + extension, opts)
    req.prepare
    (block || @block)&.call(req.data_struct)
    req
  end

  def merge_options(opts)
    @defaults.merge(
      opts.slice(:type, :dumper, :parser, :verify_ssl, :timeout).compact,
      data: @defaults[:data].merge(opts[:data] || {}),
      header: @defaults[:header].merge(opts[:header] || {})
    )
  end

  def parse_body(body, content_type, parser)
    return '' if body.to_s.empty?

    callable = resolve_parser(parser, content_type)
    callable ? callable.call(body) : body
  end

  # :reek:UtilityFunction
  def resolve_parser(parser, content_type)
    found = parser
    if parser.is_a?(Hash)
      found = parser.fetch(content_type) do
        parser.fetch('application/json', nil) if content_type.end_with?('+json')
      end
    end
    found unless found == :none
  end
end

# Encoding helpers for query strings and response charsets.
# rubocop:disable-next Style/ClassAndModuleChildren, Style/OneClassPerFile
module WebApiMethod::Codec
  CHARSET_RE = /;\s*charset\s*=\s*"?([^";\s]+)"?/i

  module_function

  def apply_charset(body, header)
    charset = header[CHARSET_RE, 1]
    return body unless body && charset

    body.dup.force_encoding(Encoding.find(charset))
  rescue ArgumentError
    body
  end

  def query_string(data)
    query_pairs(data).join('&')
  end

  def query_pairs(data, prefix = nil)
    data.flat_map do |key, val|
      encode_param(prefix ? "#{prefix}[#{key}]" : key, val)
    end
  end

  def encode_param(name, val)
    return query_pairs(val, name) if val.is_a?(Hash)
    return ["#{escape(name)}=#{escape(val)}"] unless val.is_a?(Array)

    val.flat_map do |item|
      if item.is_a?(Hash)
        query_pairs(item, "#{name}[]")
      else
        encode_param(name, item)
      end
    end
  end

  def basic_auth(userinfo)
    user, pass = userinfo.split(':', 2)
    creds = "#{URI.decode_uri_component(user)}:" \
            "#{URI.decode_uri_component(pass.to_s)}"
    "Basic #{[creds].pack('m0')}"
  end

  # Escapes value's string representation for query string use.
  def escape(value)
    # Contraction of ERB#url_encode method
    value.to_s.b.gsub(/[^\w\-.~]/n) do |char|
      format('%%%<byte>02X', byte: char.unpack1('C'))
    end
  end
end

# Prepares and executes an HTTP request for WebApiMethod.
# rubocop:disable-next Style/ClassAndModuleChildren, Style/OneClassPerFile
class WebApiMethod::Request
  include WebApiMethod::Codec

  NO_BODY_METHODS = %i[get delete head copy move options trace].freeze
  BODY_METHODS = %i[post put patch lock unlock mkcol propfind proppatch].freeze

  attr_reader :data_struct

  def perform
    response = http_response
    body, ctype = decode_response(response, response.body)
    [WebApiMethod::ResponseError.verify!(response, body), ctype]
  end

  def initialize(url, opts)
    @data_struct = CRStruct::Open.new
    @data_struct.url = url
    @data_struct.type = opts[:type]
    @data_struct.data = opts[:data]
    @data_struct.header = opts[:header].dup
    @data_struct.dumper = opts[:dumper]
    @verify_ssl = opts.fetch(:verify_ssl, true)
    @timeout = opts[:timeout]
  end

  def prepare
    uri = URI.parse(@data_struct.url)
    apply_userinfo(uri.userinfo)
    request_uri, payload = encode_request(uri)
    assign_uri(uri, request_uri, payload)
  end

  private

  def decode_response(response, body)
    header = response['content-type'].to_s
    ctype = header.split(';', 2).first.to_s.strip.downcase
    [apply_charset(body, header), ctype]
  end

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

  def dispatch_no_body(type)
    net_http.public_send(type, @data_struct.uri, @data_struct.header)
  end

  def apply_userinfo(userinfo)
    default_header('Authorization', basic_auth(userinfo)) if userinfo
  end

  def dispatch_body(type)
    net_http.public_send(
      type, @data_struct.uri, @data_struct.payload, @data_struct.header
    )
  end

  def net_http
    Net::HTTP.new(@data_struct.host, @data_struct.port)
             .tap { configure_http(it) }
  end

  # :reek:FeatureEnvy
  def configure_http(http)
    if @timeout
      http.open_timeout = http.read_timeout = http.write_timeout = @timeout
      http.max_retries = 0
    end
    return unless @data_struct.scheme == 'https'

    http.use_ssl = true
    http.verify_mode = OpenSSL::SSL::VERIFY_NONE unless @verify_ssl
  end

  def encode_request(uri)
    req_uri = uri.request_uri
    data = @data_struct.data
    return [req_uri, ''] if data.empty?
    if BODY_METHODS.include?(@data_struct.type)
      return [req_uri, dump_payload(data)]
    end

    append_query(uri, req_uri, query_string(data))
  end

  def default_header(name, value)
    header = @data_struct.header
    return if header.keys.any? { it.to_s.casecmp?(name) }

    header[name] = value
  end

  # :reek:UtilityFunction
  def append_query(uri, req_uri, payload)
    return [req_uri, ''] if payload.empty?

    sep = uri.query ? '&' : '?'
    ["#{req_uri}#{sep}#{payload}", payload]
  end

  def dump_payload(data)
    dumper = @data_struct.dumper
    if dumper && dumper != :none
      if dumper == WebApi::DEFAULT_DUMPER
        default_header('Content-Type', 'application/json')
      end
      dumper.call(data)
    else
      default_header('Content-Type', 'application/x-www-form-urlencoded')
      query_string(data)
    end
  end
end

WebApiMethod.private_constant :Request, :Codec
