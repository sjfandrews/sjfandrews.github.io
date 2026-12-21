# Jekyll normalises post dates to the build machine's time zone.
Jekyll::Hooks.register :site, :post_read do |site|
  site.posts.docs.each do |post|
    offset = post.data["display_offset"]
    post.data["date"] = post.date.getlocal(offset) if offset
  end
end
