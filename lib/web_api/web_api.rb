# rubocop:disable Style/FrozenStringLiteralComment
# :reek:DataClump
# :reek:IrresponsibleModule
# :reek:MissingSafeMethod
# :reek:TooManyInstanceVariables
class WebApi
  # rubocop:disable-next Style/ClassMethods, Naming/AccessorMethodName
  # rubocop:disable-next Style/TernaryParentheses, Layout/SpaceAroundOperators
  def WebApi.get_dumper
    (defined? JSON)? JSON.method(:dump) : :none
  end

  # rubocop:disable-next Style/ClassMethods, Naming/AccessorMethodName
  # rubocop:disable-next Style/RedundantReturn
  def WebApi.get_parsers
    parsers = Hash.new :none
    parsers['application/json'] = JSON.method(:parse)    if defined? JSON
    parsers['text/csv']  = CSV.method(:parse)            if defined? CSV
    parsers['text/html'] = Nokogiri::HTML.method(:parse) if defined? Nokogiri
    return parsers
  end

  # :reek:LongParameterList
  # rubocop:disable-next Metrics/ParameterLists, Style/ParallelAssignment
  # rubocop:disable-next Layout/AssignmentIndentation, Layout/ExtraSpacing
  def initialize(base =  '',
                 type:   :get,
                 data:   {},
                 header: {},
                 dumper: WebApi.get_dumper,
                 parser: WebApi.get_parsers,
                 &block)
    @base, @type, @data, @header, @dumper, @parser, @block =
     base,  type,  data,  header,  dumper,  parser,  block
    @strict = false
    @webmethods = {}
  end

  # :reek:BooleanParameter
  # :reek:UncommunicativeParameterName
  # rubocop:disable-next Naming/MethodParameterName
  # rubocop:disable-next Style/OptionalBooleanParameter
  def strict!(t = true)
    @strict = t
  end

  # :reek:ControlParameter
  # :reek:LongParameterList
  # rubocop:disable-next Metrics/ParameterLists, Layout/ExtraSpacing
  # rubocop:disable-next Layout/ParameterAlignment, Layout/SpaceAroundOperators
  # rubocop:disable-next Style/RedundantParentheses
  def add(method, target =  method.to_s,
                  type:   @type,
                  data:   {},
                  header: {},
                  dumper: @dumper,
                  parser: @parser,
                  &block)
    @webmethods[method] = WebApiMethod.new(@base+target,
                                           type,
                                           @data.merge(data),
                                           @header.merge(header),
                                           dumper,
                                           parser,
                                           &(block || @block))
  end

  # :reek:LongParameterList
  # rubocop:disable-next Style/MissingRespondToMissing, Metrics/ParameterLists
  # rubocop:disable-next Layout/SpaceBeforeComma, Layout/ExtraSpacing
  # rubocop:disable-next Layout/ParameterAlignment, Style/ArgumentsForwarding
  # rubocop:disable-next Style/PreferredHashMethods, Style/ParallelAssignment
  def method_missing(symbol , extension =  '',
                              type:   nil,
                              data:   {},
                              header: {},
                              dumper: nil,
                              parser: nil,
                              &block)
    unless @webmethods.has_key? symbol
      super if @strict
      add symbol
    end
    # user passed data as first argument?
    extension, data = '', extension unless extension.is_a? String
    @webmethods[symbol].run(extension, type, data, header, dumper, parser,
                            &block)
  end
end
# rubocop:enable Style/FrozenStringLiteralComment
