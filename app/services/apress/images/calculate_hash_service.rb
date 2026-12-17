# frozen_string_literal: true

require 'phashion'
require 'mini_magick'

module Apress
  module Images
    class CalculateHashService
      def self.call(record_or_file)
        new.call(record_or_file)
      end

      def call(record_or_file)
        @tmp_files = []

        begin
          path = resolve_source_path(record_or_file)
          hash = Phashion::Image.new(path).mh_fingerprint
        ensure
          @tmp_files.each(&:close!)
        end

        # получаем из массива интов строку из битов
        hash.flat_map { |byte| byte.to_s(2).rjust(8, '0').chars }.join
      end

      private

      def resolve_source_path(record_or_file)
        if record_or_file.respond_to?(:img)
          extension = File.extname(record_or_file.img_file_name.to_s).delete('.').downcase

          tmp = Tempfile.new(['hash_calc', ".#{extension}"])
          @tmp_files << tmp
          record_or_file.img.copy_to_local_file(:original, tmp.path)
          path = tmp.path.to_s
        else
          path = record_or_file.path.to_s
        end

        webp_format?(path) ? convert_webp_to_jpg(path) : path
      end

      def convert_webp_to_jpg(path)
        tmp = Tempfile.new(['hash_calc', '.jpg'])
        @tmp_files << tmp

        image = ::MiniMagick::Image.open(path)
        image.format 'jpg'
        image.write tmp.path

        tmp.path
      end

      def webp_format?(path)
        File.extname(path).delete('.').downcase == 'webp'
      end
    end
  end
end
