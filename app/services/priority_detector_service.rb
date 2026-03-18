class PriorityDetectorService
  KEYWORDS = {
    high:   /\b(high|urgent|critique|bloquant|blocker|critical|asap|crash|down|broken|p0|p1)\b/i,
    medium: /\b(medium|med|normal|moderate|p2)\b/i,
    low:    /\b(low|mineur|minor|suggestion|amélioration|enhancement|p3|p4)\b/i
  }.freeze

  def self.detect(text)
    return :uncategorized if text.blank?

    KEYWORDS.each do |priority, pattern|
      return priority if pattern.match?(text)
    end

    :uncategorized
  end
end
