# frozen_string_literal: true

require 'lib/settings'

module View
  module Game
    module Part
      class MultiPhaseRevenue < Snabberb::Component
        include Lib::Settings

        needs :revenues
        needs :game, default: nil, store: true
        needs :transform, default: 'translate(0 0)'

        HEIGHT = 27
        TOP = -12
        BOTTOM = HEIGHT + TOP
        LABEL_Y = -22

        def render
          width = box_width
          left = -(width * @revenues.size * 0.5)

          boxes = @revenues.each_with_index.map do |(phase_names, revenue), index|
            h(:g, { attrs: { transform: "translate(#{left + (index * width)} 0)" } }, render_box(phase_names, revenue, width))
          end

          h(:g, { attrs: { transform: @transform } }, boxes)
        end

        private

        def box_width
          @revenues.map do |phase_names, revenue|
            [label(phase_names).size * 8, revenue_text(revenue).size * 16].max
          end.max
        end

        def render_box(phase_names, revenue, width)
          fill = phase_fill(phase_names.first)
          corner_fill = phase_fill(phase_names.last)
          font_color = contrast_on(fill)
          center = width * 0.5

          [
            h(:rect, attrs: { fill: fill, width: width, height: HEIGHT, y: TOP }),
            (render_corner(corner_fill, width) if corner_fill != fill),
            h(:text, { attrs: text_attrs(center, LABEL_Y, '#000000') }, label(phase_names)),
            h('text.number', { attrs: text_attrs(center, 0, font_color).merge(stroke: font_color) }, revenue_text(revenue)),
          ].compact
        end

        def render_corner(fill, width)
          h(:polygon, attrs: { fill: fill, points: "#{width},#{TOP} #{width},#{BOTTOM} 0,#{BOTTOM}" })
        end

        def text_attrs(x, y, fill)
          { transform: "translate(#{x} #{y})", fill: fill, 'text-anchor': 'middle', 'dominant-baseline': 'central' }
        end

        def phase_fill(phase_name)
          color = @game ? @game.phase_color(phase_name) : :white
          color_for(color) || color
        end

        def label(phase_names)
          phase_names.join('/')
        end

        def revenue_text(revenue)
          revenue.zero? ? '—' : revenue.to_s
        end
      end
    end
  end
end
