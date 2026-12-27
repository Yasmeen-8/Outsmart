//
//  FunFacts.swift
//  Outsmart
//
//  Created by Zahraa on 25/12/2026.
//

import Foundation

struct FunFacts {

    static let facts: [String] = [
        // Space and Astronomy
        "A day on Venus is longer than its year.",
        "Sunlight takes approximately eight minutes to reach Earth.",
        "Jupiter has the shortest day of all the planets in our solar system.",
        "The Moon moves approximately 3.8 centimeters away from Earth each year.",
        "Saturn is less dense than water on average.",
        "Mars is home to Olympus Mons, the largest known volcano in our solar system.",
        "The Sun contains approximately 99.86 percent of the solar system's mass.",
        "Neptune takes approximately 165 Earth years to orbit the Sun.",
        "Uranus rotates almost on its side.",
        "The Moon has no substantial atmosphere to protect it from incoming meteoroids.",
        // Animals
        "Octopuses have three hearts and blue blood.",
        "Sharks existed before trees appeared on Earth.",
        "Butterflies can taste with their feet.",
        "Dolphins use distinctive whistles to identify one another.",
        "Wombats produce cube-shaped droppings.",
        "A group of flamingos is called a flamboyance.",
        "Crows can recognize individual human faces.",
        "Hummingbirds can fly backwards.",
        "Sea otters sometimes hold hands while resting to avoid drifting apart.",
        "Axolotls can regenerate lost limbs and parts of certain organs.",
        // Human Body
        "The typical adult human body contains 206 bones.",
        "The human brain uses about 20 percent of the body's energy at rest.",
        "The skin is the largest organ in the human body.",
        "The smallest bone in the human body is located in the middle ear.",
        "The cornea receives oxygen directly from the air through the tear film.",
        "Human teeth are not bones.",
        "The liver can regenerate a significant portion of its lost tissue.",
        "Your left lung is smaller than your right lung to make room for your heart.",
        "Red blood cells typically circulate for approximately 120 days.",
        "Brain tissue itself does not contain pain receptors.",
        // Geography
        "Antarctica is the largest desert on Earth.",
        "The Pacific Ocean is larger than all Earth's land area combined.",
        "Canada has the longest coastline of any country.",
        "Africa is the only continent crossed by both the Equator and the Prime Meridian.",
        "Russia spans 11 time zones.",
        "Mount Everest is the highest mountain above sea level.",
        "Lake Baikal contains approximately one-fifth of the world's unfrozen surface freshwater.",
        "The Dead Sea shoreline is the lowest exposed land area on Earth.",
        "Vatican City is the smallest independent country in the world.",
        "Istanbul is located across two continents, Europe and Asia.",
        // History
        "The Great Pyramid of Giza was already more than 2,000 years old when Cleopatra lived.",
        "Teaching at the University of Oxford began before the Aztec Empire was founded.",
        "The first modern Olympic Games were held in Athens in 1896.",
        "Paper was invented in ancient China.",
        "The first artificial satellite was launched in 1957.",
        "The Great Wall of China was built and rebuilt over many centuries.",
        "Ancient Romans used concrete in many of their buildings.",
        "The Wright brothers achieved their first controlled, sustained powered airplane flight in 1903.",
        "The Rosetta Stone helped scholars decipher ancient Egyptian hieroglyphs.",
        "The ancient Dilmun civilization was centered in the region of modern Bahrain.",
        // Technology
        "The first website became publicly available in 1991.",
        "The World Wide Web was invented by Tim Berners-Lee.",
        "Bluetooth was named after a tenth-century Scandinavian king.",
        "The first computer mouse prototype had a wooden shell.",
        "QR codes were originally developed to track automotive components.",
        "The first commercially available handheld mobile phone was introduced in 1983.",
        "GPS satellites require corrections based on Einstein's theory of relativity.",
        "The first email sent between networked computers dates back to 1971.",
        "Ada Lovelace published an algorithm intended for a mechanical computing machine in 1843.",
        "The internet and the World Wide Web are not the same thing.",
        // Physics and Chemistry
        "Sound travels faster through water than through air.",
        "Light travels at approximately 300,000 kilometers per second in a vacuum.",
        "Water expands when it freezes under ordinary conditions.",
        "Lightning can heat surrounding air to temperatures hotter than the surface of the Sun.",
        "Diamonds and graphite are both made of carbon.",
        "Sound cannot travel through a perfect vacuum.",
        "Pure gold is so malleable that it can be hammered into extremely thin sheets.",
        "Helium was identified in the Sun's spectrum before it was discovered on Earth.",
        "A rainbow is actually a full circle, although the ground usually blocks part of it.",
        "Water can exist as a solid, liquid and gas simultaneously at its triple point.",
        // Mathematics
        "The smallest prime number is 2.",
        "Zero is neither positive nor negative.",
        "Two is the only even prime number.",
        "The digits of pi continue forever without repeating in a fixed pattern.",
        "A full rotation contains 360 degrees.",
        "The angles inside a triangle add up to 180 degrees in Euclidean geometry.",
        "The number 0.999 repeating is mathematically equal to 1.",
        "There are infinitely many prime numbers.",
        "A Mobius strip has only one side and one boundary.",
        "The word algebra comes from the Arabic word al-jabr.",
        // Food
        "Bananas are botanically classified as berries.",
        "Strawberries are not true berries in botanical classification.",
        "Peanuts are legumes rather than true nuts.",
        "White chocolate contains cocoa butter but no nonfat cocoa solids.",
        "Pineapples develop from many individual flowers that fuse together.",
        "Carrots naturally come in several colors, including purple and yellow.",
        "Vanilla comes from the fruit of certain orchid species.",
        "Capsaicin is the compound responsible for the heat in chili peppers.",
        "Cashews grow attached to the bottom of a fruit-like structure called a cashew apple.",
        "Coffee beans are actually seeds found inside coffee fruits.",
        // Nature and Environment
        "Bamboo is a type of grass.",
        "Earth's atmosphere is approximately 78 percent nitrogen.",
        "Trees transport water from their roots to their leaves through xylem.",
        "Some individual bristlecone pine trees are more than 4,000 years old.",
        "Coral reefs are built by tiny animals called coral polyps.",
        "Mangrove forests help protect coastlines from erosion.",
        "Ocean photosynthesis accounts for roughly half of global oxygen production.",
        "Fungi are more closely related to animals than to plants.",
        "Some seeds can remain dormant for many years before germinating.",
        "Earth's magnetic field helps protect the planet from charged particles from the Sun.",
        // Language and Culture
        "The word algorithm comes from the name of mathematician Al-Khwarizmi.",
        "Arabic is one of the six official languages of the United Nations.",
        "The word alphabet comes from the Greek letters alpha and beta.",
        "The word robot comes from a Czech word associated with forced labor.",
        "The word emoji originated in Japanese.",
        "Braille is a tactile writing system based on patterns of raised dots.",
        "Sign languages have their own grammar and linguistic structures.",
        "The word karaoke comes from Japanese and means empty orchestra.",
        "Mandarin Chinese uses tones that can change the meaning of a word.",
        "Thousands of distinct languages are spoken around the world today.",
        // Art, Music and General Knowledge
        "The Eiffel Tower expands slightly in hot weather.",
        "A standard modern piano has 88 keys.",
        "Beethoven continued composing music after experiencing severe hearing loss.",
        "Leonardo da Vinci often wrote his notes using mirror writing.",
        "The Mona Lisa is painted on a wooden panel rather than canvas.",
        "The violin typically has four strings.",
        "The saxophone was invented by Adolphe Sax.",
        "The five Olympic rings represent the union of five continents.",
        "A standard chessboard contains 64 squares.",
        "The international maritime distress signal SOS was chosen for its simple Morse code pattern."
    ]

    static func randomFact() -> String {
        return facts.randomElement() ?? "There is always something new to learn."
    }
}
