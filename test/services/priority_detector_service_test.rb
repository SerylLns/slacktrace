require "test_helper"

class PriorityDetectorServiceTest < ActiveSupport::TestCase
  test "détecte HIGH" do
    assert_equal :high, PriorityDetectorService.detect("HIGH - bug sur le calendrier")
    assert_equal :high, PriorityDetectorService.detect("C'est urgent, le client ne peut plus se connecter")
    assert_equal :high, PriorityDetectorService.detect("CRITIQUE : l'app est down")
    assert_equal :high, PriorityDetectorService.detect("P0 - timeout sur toutes les requêtes")
  end

  test "détecte MEDIUM" do
    assert_equal :medium, PriorityDetectorService.detect("MEDIUM - problème d'affichage")
    assert_equal :medium, PriorityDetectorService.detect("medium priority issue")
    assert_equal :medium, PriorityDetectorService.detect("P2 - amélioration mineure")
    assert_equal :medium, PriorityDetectorService.detect("MED - problème d'affichage")
  end

  test "détecte LOW" do
    assert_equal :low, PriorityDetectorService.detect("LOW - suggestion UI")
    assert_equal :low, PriorityDetectorService.detect("C'est mineur, pas pressé")
    assert_equal :low, PriorityDetectorService.detect("P4 - enhancement pour plus tard")
  end

  test "retourne uncategorized si aucun mot-clé" do
    assert_equal :uncategorized, PriorityDetectorService.detect("Je n'arrive pas à créer un logement")
    assert_equal :uncategorized, PriorityDetectorService.detect("Question sur la facturation")
  end

  test "retourne uncategorized si texte vide" do
    assert_equal :uncategorized, PriorityDetectorService.detect("")
    assert_equal :uncategorized, PriorityDetectorService.detect(nil)
  end

  test "HIGH prime sur les autres mots-clés" do
    assert_equal :high, PriorityDetectorService.detect("HIGH - low priority item but urgent")
  end
end
