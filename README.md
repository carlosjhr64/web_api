# WebApi

* [VERSION 3.0.261222](https://www.github.com/carlosjhr64/web_api)
* [github](https://www.github.com/carlosjhr64/web_api)
* [rubygems](https://rubygems.org/gems/web_api)

## DESCRIPTION:

Lightweight Ruby client for HTTP APIs. Configure a base URL and shared
defaults once, register endpoints with `#add` (or opt into dynamic calls),
and let `WebApi` handle request building and lazy response parsing for JSON,
CSV, HTML, or plain text.

## INSTALL:

* Required Ruby version: `>= 4.0`
```console
$ gem install web_api
```

## SYNOPSIS:

```ruby
require 'web_api'

api = WebApi.new('https://rubygems.org/api/v1/')
api.add(:gem, 'gems/')
info = api.gem('web_api.json') # => parsed JSON Hash

# POST with shared headers and JSON body (default dumper):
client = WebApi.new(
  'https://api.example.org/v1/',
  header: { 'Authorization' => 'Bearer TOKEN' }
)
client.add(:items, type: :post)
client.items(data: { name: 'widget' })

# Pass :none to skip dumping (form-encoded body) or parsing (raw String):
raw = client.items({ name: 'widget' }, dumper: :none, parser: :none)
```

Requests are built in three layered steps -- `WebApi.new`, `#add`, and
`#<method>` -- each accepting an optional path extension string plus shared
keyword options:

* `type:` - HTTP verb symbol (default `:get`; supports `:get`, `:delete`,
  `:head`, `:copy`, `:move`, `:options`, `:trace`, `:post`, `:put`, `:patch`,
  `:lock`, `:unlock`, `:mkcol`, `:propfind`, `:proppatch`).
* `data:` - `Hash` of query or body parameters (merged across steps).
* `header:` - `Hash` of HTTP headers (merged across steps).
* `dumper:` - callable for body-bearing verbs (default: lazy `JSON.dump` with
  `application/json`; `:none` sends URL-encoded params with
  `application/x-www-form-urlencoded`).
* `parser:` - callable, `Hash` keyed by `Content-Type`, or `:none` (default:
  lazy `JSON.parse`, `CSV.parse`, and `Nokogiri::HTML.parse`).
* `verify_ssl:` - verify TLS certificates on `https` (default `true`).
* `timeout:` - open/read/write timeout in seconds with retries disabled
  (default `nil`).

Additional notes:

* URLs are built by string concatenation (include trailing `/` on base URLs
  and pass pre-escaped path segments).
* `#add(:foo)` defaults the path extension to `'foo'`.
* Passing a `Hash` as the first argument to `#<method>` is shorthand for
  `#<method>('', data: hash)`.
* Set `api.strict = false` to auto-add unregistered endpoints on first call
  (strict mode is enabled by default).
* Non-2xx responses raise `WebApiMethod::ResponseError` (exposing `#code`,
  `#body`, and `#response`).
* `JSON`, `CSV`, and `Nokogiri` are autoloaded only when actually used.

See [examples](https://github.com/carlosjhr64/web_api/tree/master/examples)
for runnable CLI scripts covering JSON (`rubygems`), HTML (`wiktionary`), CSV
(`http_status`), and plain text (`wttr`).
## LICENSE:

(The MIT License)

Copyright (c) 2026 CarlosJHR64

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
'Software'), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED 'AS IS', WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
