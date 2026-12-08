# frozen_string_literal: true
# 우아생활: 안심택배함·푸드트럭존 × 지역 목록 페이지
require_relative 'cat_pages'

module WooaCatSite
  KINDS = {
    '택배함' => ['locker', '안심택배함'],
    '푸드트럭' => ['foodtruck', '푸드트럭 영업구역']
  }.freeze

  def self.rows(site, file)
    path = File.join(site.source, file)
    File.exist?(path) ? JSON.parse(File.read(path, encoding: 'utf-8')).reject { |r| r['slug'].to_s.empty? } : []
  end

  def self.facts(lines)
    lines.empty? ? '' : %(<ul class="hub-facts">#{lines.map { |l| "<li>#{WooaHub.h(l)}</li>" }.join}</ul>)
  end

  class Generator < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      items = WooaCatSite.rows(site, '_rawdata/locker.json').map do |r|
        extra = []
        extra << "무료 보관 #{r['freeUseTime']}시간" if r['freeUseTime'].to_i.positive?
        extra << "초과 #{r['arrsUnitTime']}시간당 #{WooaHub.comma(r['arrs'].to_i)}원" if r['arrs'].to_i.positive? && r['arrsUnitTime'].to_i.positive?
        { name: r['fcltyName'], url: "/locker/#{r['slug']}/", cats: ['택배함'], sido: r['doShort'], city: r['sigungu'].to_s,
          dong: WooaCat.jibun_dong(r['addr']), addr: r['addr'], phone: r['customerTel'].to_s, sub: '안심택배함', extra: extra.join(' · ') }
      end
      items += WooaCatSite.rows(site, '_rawdata/foodtruck.json').map do |r|
        extra = []
        extra << "평일 #{r['weekdayOpen']}~#{r['weekdayClose']}" unless r['weekdayOpen'].to_s.empty?
        extra << "허용 대수 #{r['vehicleCount']}대" if r['vehicleCount'].to_i.positive?
        extra << "사용료 #{WooaHub.comma(r['rentFee'].to_i)}원" if r['rentFee'].to_i.positive?
        { name: r['zoneName'], url: "/foodtruck/#{r['slug']}/", cats: ['푸드트럭'], sido: r['doShort'], city: r['sigungu'].to_s,
          dong: WooaCat.jibun_dong(r['addr']), addr: r['addr'], phone: r['tel'].to_s, sub: '푸드트럭 영업구역', extra: extra.join(' · ') }
      end
      return if items.empty?

      builder = WooaCat::Builder.new(site, items, conf)
      n = builder.build
      site.pages.each do |page|
        next unless page.data['layout'].to_s.end_with?('region')

        sido = page.data['do_name'] || page.data['region'] || page.data['doShort']
        page.data['catLinks'] = builder.links_for(sido) if sido
      end
      Jekyll.logger.info 'CatGenerator:', "분류×지역 페이지 #{n}개"
    end

    private

    def conf
      {
        slugs: KINDS.to_h { |c, v| [c, v[0]] },
        labels: KINDS.to_h { |c, v| [c, v[1]] },
        title_tail: '위치·이용시간·요금',
        index_title: '지역별 안심택배함·푸드트럭존 찾기',
        index_lead: '무인 안심택배함과 푸드트럭 영업 허가구역을 시도, 시군구, 동네별로 볼 수 있습니다.',
        source: '전국안심택배함표준데이터와 전국푸드트럭허가구역표준데이터 기준입니다. 운영 여부와 요금은 관리 기관에 확인하세요.',
        stats: method(:stats),
        faq: [
          ['이용 전에 확인할 것은?', '운영 시간, 요금, 신청 방법은 지역마다 다릅니다. 관리 기관에 확인하세요.']
        ]
      }
    end

    def stats(list, _kind)
      with_phone = list.count { |i| !i[:phone].empty? }
      WooaCatSite.facts(with_phone.positive? ? ["전화 문의가 가능한 곳: #{WooaHub.comma(with_phone)}곳"] : [])
    end
  end
end
