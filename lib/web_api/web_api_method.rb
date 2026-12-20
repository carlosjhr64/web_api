# rubocop:disable Style/FrozenStringLiteralComment
# :reek:IrresponsibleModule
# :reek:TooManyInstanceVariables
class WebApiMethod
  # :reek:IrresponsibleModule
  class ResponseError < ::RuntimeError
  end
  # :reek:IrresponsibleModule
  # rubocop:disable-next Layout/EmptyLineBetweenDefs
  class UnsupportedMethodError < ::RuntimeError
  end

  OK = 200..299

  # Escapes value's string representation for query string use.
  # :reek:UncommunicativeParameterName
  # rubocop:disable-next Naming/MethodParameterName
  # rubocop:disable-next Layout/SpaceBeforeBlockBraces
  # rubocop:disable-next Layout/SpaceInsideBlockBraces, Style/FormatString
  # rubocop:disable-next Style/StringLiterals, Layout/SpaceAfterComma
  # rubocop:disable-next Style/ItBlockParameter
  def escape(s)
    # Contraction of ERB#url_encode method
    s.to_s.b.gsub(/[^\w\-.~]/n){sprintf("%%%02X",_1.unpack1("C"))}
  end

  # :reek:FeatureEnvy
  # rubocop:disable-next Naming/MethodParameterName, Style/InverseMethods
  # rubocop:disable-next Layout/SpaceBeforeBlockBraces
  # rubocop:disable-next Layout/SpaceInsideBlockBraces
  # rubocop:disable-next Style/ItBlockParameter, Style/NumberedParametersLimit
  def query_string(ah)
    case ah
    when Array
      ah.select{!_1.empty?}.map{query_string _1}.join('&')
    when Hash
      ah.map{"#{_1}=#{escape _2}"}.join('&')
    else
      ah.to_s
    end
  end

  # :reek:LongParameterList
  # rubocop:disable-next Metrics/ParameterLists, Style/ParallelAssignment
  # rubocop:disable-next Layout/AssignmentIndentation, Layout/ExtraSpacing
  def initialize(target, type, data, header, dumper, parser, &block)
    @target, @type, @data, @header, @dumper, @parser, @block =
     target,  type,  data,  header,  dumper,  parser,  block
  end

  # uri_parse(request: CRStruct) -> N/A
  # Expects request to have url, data, type, and dumper.
  # Sets the request's scheme, host, port, uri, and payload
  # :reek:DuplicateMethodCall
  # :reek:FeatureEnvy
  # :reek:TooManyStatements
  # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength
  # rubocop:disable-next Style/ConditionalAssignment, Layout/SpaceAroundOperators
  # rubocop:disable-next Lint/AssignmentInCondition, Style/AndOr
  # rubocop:disable-next Style/ParallelAssignment, Layout/AssignmentIndentation
  # rubocop:disable-next Layout/ExtraSpacing
  def uri_parse(request)
    uri = URI.parse(request.url)
    request_uri = uri.request_uri
    payload = ''
    unless request.data.empty?
      if request.type == :post
        if dumper=request.dumper and (dumper!=:none)
          payload = dumper.call(request.data)
        else
          payload = query_string(request.data)
        end
      else
        payload = query_string(request.data)
        request_uri += (uri.query ? '&' : '?') + payload
      end
    end
    request.scheme, request.host, request.port, request.uri, request.payload =
        uri.scheme,     uri.host,     uri.port, request_uri,         payload
  end

  # :reek:ControlParameter
  # :reek:LongParameterList
  # :reek:TooManyStatements
  # rubocop:disable-next Metrics/AbcSize, Metrics/CyclomaticComplexity
  # rubocop:disable-next Metrics/MethodLength, Metrics/PerceivedComplexity
  # rubocop:disable-next Metrics/ParameterLists, Layout/SpaceAroundOperators
  # rubocop:disable-next Style/SafeNavigation, Style/AndOr, Style/RedundantReturn
  def run(extension, type, data, header, dumper, parser, &block)
    request        = CRStruct::Open.new
    request.url    = @target+extension
    request.type   = type || @type
    request.data   = @data.merge(data)
    request.header = @header.merge(header)
    request.dumper = dumper || @dumper

    parser ||= @parser
    block  ||= @block

    uri_parse(request)
    block.call(request) if block

    body, content = http_response_body(request)
    parser = parser[content]   if parser.is_a? Hash
    body   = parser.call(body) if parser and parser!=:none
    return body
  end

  # :reek:DuplicateMethodCall
  # :reek:FeatureEnvy
  # rubocop:disable-next Style/StderrPuts, Style/RedundantReturn
  # rubocop:disable-next Layout/SpaceAfterComma
  def http_response_body(request)
    response = http_response(request)
    unless OK === response.code.to_i
      $stderr.puts response.code
      $stderr.puts response.body
      raise ResponseError, response.message
    end
    return response.body, response['content-type'].sub(/;.*$/,'')
  end

  # :reek:DuplicateMethodCall
  # :reek:FeatureEnvy
  # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength
  # rubocop:disable-next Layout/MultilineMethodCallIndentation
  # rubocop:disable-next Layout/ArgumentAlignment
  def http_response(request)
    http = net_http(request)
    case request.type
    when :get, :delete, :head, :copy, :move, :options, :trace
      http.method(request.type).call request.uri, request.header
    when :post, :patch, :lock, :unlock, :mkcol, :propfind, :proppatch
      http.method(request.type)
        .call request.uri, request.payload, request.header
    else
      raise UnsupportedMethodError,
        "Method type #{type}(#{type.class}) not supported by WebApi."
    end
  end

  # :reek:UtilityFunction
  # rubocop:disable-next Layout/SpaceAroundOperators, Style/RedundantReturn
  def net_http(request)
    http = Net::HTTP.new(request.host, request.port)
    http.use_ssl = request.scheme=='https'
    return http
  end
end
# rubocop:enable Style/FrozenStringLiteralComment
