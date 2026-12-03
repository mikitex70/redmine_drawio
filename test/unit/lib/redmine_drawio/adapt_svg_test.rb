# frozen_string_literal: true

require 'test_helper'

module RedmineDrawio
  class AdaptSvgTest < ActiveSupport::TestCase

    # Single <script> tag
    def test_removes_single_script_tag
      svg = '<svg><script>alert(1)</script><circle/></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_not_includes result, 'alert(1)'
    end

    # Multiple <script> tags
    def test_removes_all_script_tags
      svg = '<svg><script>alert(1)</script><script>alert(2)</script></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_not_includes result, 'alert(1)'
      assert_not_includes result, 'alert(2)'
    end

    # Multiline script block
    def test_removes_multiline_script_tag
      svg = "<svg><script>\nalert(1)\n</script></svg>"
      result = Macros.adaptSvg(svg, nil)
      assert_not_includes result, 'alert(1)'
    end

    # Case-mixed tag name
    def test_removes_mixed_case_script_tag
      svg = '<svg><sCriPt>alert(1)</sCriPt><circle/></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_not_includes result, 'alert(1)'
    end

    # Event handler on root element
    def test_removes_onload_handler
      svg = '<svg onload="alert(1)"><circle/></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_no_match(/onload/i, result)
      assert_not_includes result, 'alert(1)'
    end

    # Event handler on a child element
    def test_removes_onclick_handler
      svg = '<svg><rect onclick="alert(1)" width="10" height="10"/></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_no_match(/onclick/i, result)
      assert_not_includes result, 'alert(1)'
    end

    # javascript: URL in href
    def test_neutralizes_javascript_href
      svg = '<svg><a href="javascript:alert(1)">click</a></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_no_match(/javascript:/i, result)
    end

    # javascript: URL in xlink:href (SVG-specific)
    def test_neutralizes_javascript_xlink_href
      svg = '<svg><a xlink:href="javascript:alert(1)">click</a></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_no_match(/javascript:/i, result)
    end

    # Safe content must be preserved
    def test_preserves_safe_svg_content
      svg = '<svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="40" fill="red"/></svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_includes result, '<circle'
      assert_includes result, 'fill="red"'
    end

    # A pixel size is applied to the root svg tag and the height is removed
    def test_applies_pixel_size
      svg = '<svg xmlns="x" width="203px" height="74px"><rect width="200"/></svg>'
      result = Macros.adaptSvg(svg, '300px')
      assert_includes result, 'viewBox="0 0 203 74"'
      assert_includes result, 'width="300px"'
      assert_not_includes result, 'width="203px"'
      assert_not_includes result, 'height="74px"'
    end

    # A percentage size is applied to the root svg tag and the height is removed
    def test_applies_percentage_size
      svg = '<svg xmlns="x" width="203px" height="74px"><rect width="200"/></svg>'
      result = Macros.adaptSvg(svg, '50%')
      assert_includes result, 'viewBox="0 0 203 74"'
      assert_includes result, 'width="50%"'
      assert_not_includes result, 'width="203px"'
      assert_not_includes result, 'height="74px"'
    end

    # The HTML parser treats `<iframe ... />` as an unclosed opening tag that
    # swallows the rest of the SVG
    def test_does_not_self_close_iframe
      svg = '<svg xmlns="http://www.w3.org/2000/svg">' \
            '<foreignObject><body xmlns="http://www.w3.org/1999/xhtml">' \
            '<iframe src="https://example.org/"></iframe>' \
            '</body></foreignObject>' \
            '<text x="0" y="0">trailing</text>' \
            '</svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_no_match(%r{<iframe[^>]*/>}, result, 'iframe must not be self-closed')
      assert_includes result, '</iframe>'
      assert_includes result, 'trailing', 'trailing markup must survive serialization'
    end

    # The HTML parser reads `</br>` as a second line break
    def test_keeps_void_elements_self_closed
      svg = '<svg xmlns="http://www.w3.org/2000/svg">' \
            '<foreignObject><div xmlns="http://www.w3.org/1999/xhtml">line 1<br/>line 2</div></foreignObject>' \
            '</svg>'
      result = Macros.adaptSvg(svg, nil)
      assert_includes result, 'line 1<br/>line 2'
      assert_not_includes result, '</br>'
    end

  end
end
