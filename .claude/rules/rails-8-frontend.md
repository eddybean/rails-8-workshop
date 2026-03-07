# Rails 8 Frontend: Hotwire, Turbo, Stimulus

## Hotwire Philosophy

Hotwire (HTML Over The Wire) is the Rails 8 default for building interactive UIs. The guiding principle: **render HTML on the server, send HTML over the wire, minimize JavaScript**.

Order of preference for adding interactivity:
1. Plain HTML + Turbo Drive (zero JS needed)
2. Turbo Frames (scoped partial updates)
3. Turbo Streams (targeted multi-element updates)
4. Stimulus controllers (behavior sprinkles)
5. Custom JavaScript (last resort)

Do not reach for a JavaScript framework (React, Vue) for problems Hotwire can solve.

## Turbo Drive

Turbo Drive intercepts all `<a>` clicks and `<form>` submissions, replacing full-page reloads with fetch + DOM swap. It is on by default — no code needed.

Opt out for specific links when necessary:

```erb
<%= link_to "Download PDF", report_path(@report), data: { turbo: false } %>
```

Use status codes correctly — Turbo Drive behavior depends on them:

```ruby
# Successful form submission: redirect (303)
def create
  @post = Post.new(post_params)
  if @post.save
    redirect_to @post                           # 302 → Turbo follows redirect
  else
    render :new, status: :unprocessable_entity  # 422 → Turbo re-renders form in place
  end
end
```

## Turbo Frames

Frames scope navigation and form submissions to a named section of the page:

```erb
<!-- Show page: wrap a section in a frame -->
<%= turbo_frame_tag "post-#{@post.id}" do %>
  <h2><%= @post.title %></h2>
  <%= link_to "Edit", edit_post_path(@post) %>
<% end %>

<!-- Edit page: same frame ID — Turbo swaps only this frame -->
<%= turbo_frame_tag "post-#{@post.id}" do %>
  <%= form_with model: @post do |f| %>
    <%= f.text_field :title %>
    <%= f.submit %>
  <% end %>
<% end %>
```

Use `lazy` loading for frames that should load after initial page render:

```erb
<%= turbo_frame_tag "comments", src: post_comments_path(@post), loading: :lazy do %>
  <p>Loading comments...</p>
<% end %>
```

## Turbo Streams

Streams allow a single request to update multiple DOM elements. Use after a form submission or from ActionCable broadcasts:

```ruby
# Controller: respond with stream
def create
  @comment = @post.comments.build(comment_params)
  if @comment.save
    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to @post }
    end
  end
end
```

```erb
<!-- app/views/comments/create.turbo_stream.erb -->
<%= turbo_stream.append "comments", @comment %>
<%= turbo_stream.update "comment-count", @post.comments.count %>
<%= turbo_stream.replace "comment-form", partial: "comments/form",
      locals: { post: @post, comment: Comment.new } %>
```

Available stream actions: `append`, `prepend`, `replace`, `update`, `remove`, `before`, `after`.

Broadcast from models (ActionCable integration):

```ruby
class Comment < ApplicationRecord
  after_create_commit -> {
    broadcast_append_to "comments",
      target: "comments-list",
      partial: "comments/comment",
      locals: { comment: self }
  }
end
```

## Stimulus Controllers

Stimulus adds behavior to existing HTML via data attributes. Keep controllers small and focused:

```javascript
// app/javascript/controllers/toggle_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["content"]
  static classes = ["hidden"]

  toggle() {
    this.contentTarget.classList.toggle(this.hiddenClass)
  }
}
```

```erb
<div data-controller="toggle" data-toggle-hidden-class="hidden">
  <button data-action="toggle#toggle">Show/Hide</button>
  <div data-toggle-target="content" class="hidden">
    Secret content
  </div>
</div>
```

Stimulus conventions:
- One controller = one behavior
- Use `targets` for DOM references (never `document.querySelector`)
- Use `values` for configuration passed from HTML
- Use `classes` for CSS class names (keeps JS class-agnostic)
- Use `connect()` / `disconnect()` for setup/teardown

```javascript
// Values and lifecycle example
export default class extends Controller {
  static values = { url: String, interval: { type: Number, default: 5000 } }

  connect() {
    this.timer = setInterval(() => this.refresh(), this.intervalValue)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  async refresh() {
    const response = await fetch(this.urlValue)
    this.element.innerHTML = await response.text()
  }
}
```

## Importmap (Rails 8 Default)

Importmap ships JavaScript without bundling. Use for most projects:

```ruby
# config/importmap.rb
pin "application", preload: true
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js", preload: true
pin_all_from "app/javascript/controllers", under: "controllers"
```

```javascript
// app/javascript/application.js
import "@hotwired/turbo-rails"
import "controllers"
```

Add npm packages via importmap:

```bash
bin/importmap pin chartjs
```

Use jsbundling-rails (esbuild/rollup) only when you need TypeScript, npm ecosystem, or complex bundling.

## Propshaft (Rails 8 Default Asset Pipeline)

Propshaft replaces Sprockets. It copies assets with a digest fingerprint — no compilation or transformation by default.

Rules for Propshaft:
- CSS and JS transformation/bundling must be handled externally (cssbundling-rails, jsbundling-rails)
- Asset paths use `asset_path` helper: `asset_path("logo.png")`
- Sweep asset cache after deploy: `bin/rails assets:clean`

```ruby
# config/environments/production.rb
config.assets.sweep_cache = true   # Auto-clear stale digested assets
```

## form_with and Turbo

`form_with` generates Turbo-compatible forms by default in Rails 7+:

```erb
<%= form_with model: @post do |f| %>
  <%= f.text_field :title %>
  <%= f.text_area :body %>
  <%= f.submit "Publish" %>
<% end %>

<!-- Inline Turbo Frame form -->
<%= turbo_frame_tag "post-form" do %>
  <%= form_with model: @post do |f| %>
    <%= f.text_field :title %>
    <%= f.submit %>
  <% end %>
<% end %>
```

Use `data: { turbo_confirm: "Are you sure?" }` for destructive actions:

```erb
<%= button_to "Delete", post_path(@post), method: :delete,
      data: { turbo_confirm: "This cannot be undone. Continue?" } %>
```
