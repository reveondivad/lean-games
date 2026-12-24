# Prior art

We searched for earlier work on 23 December 2026. Every piece of this repository has a precedent. This note records what we found and what we borrow from it. The numbers in brackets point to the sources at the end.

## The goals themselves are old

Our first two goals come from legal theory. Alchourrón and Bulygin define a normative system as complete when it has no gaps and consistent when it has no contradictions, in a 1971 book that later work on legal logic still builds on [1, 2]. Software engineering reached the same pair from another direction. Heitmeyer, Jeffords and Labaw check requirements tables written in the Software Cost Reduction notation for coverage and disjointness, which are our Complete and Consistent under other names [3]. Their checker found 57 disjointness violations in the requirements document of a military flight program [3, 4]. We take that as fair warning for rulebooks.

## Law as code is the parent tradition

Sergot and coauthors translate the British Nationality Act into a logic program in 1986 [5]. A later description calls it a proof of concept that covers parts of the Act [6]. Catala is a programming language built for statutes, and its authors test it on Section 121 of the United States tax code [7]. Lawsky argues that formalization is already routine in tax law through forms and their instructions, and that some parts of the law are usefully formalized while others are not [8]. A 2026 review of her later work describes rules inside Section 121 that appear to contradict each other [9].

Lean enters this line in 2022, when Bailey encodes a statute, its regulations and a tax form in Lean 4, and Lean returns a counterexample in which the form disagrees with the law [10]. In 2026 Lexifina reads the cross-references of Title 26 with a Lean checker and reports 138 drafting faults, then tests a Lean model of the 2025 income tax against three independent calculators [11, 12]. In December 2026 the same group reports 1,516 faults of logic across the federal law in force, in six classes that include conflicting rules, impossible rules, circular definitions and gaps [57]. Lawlib holds law as Lean definitions and states a divergence between two sources of law as a theorem [58]. `Rulebook/Logic.lean` asks for the same classes of fault in a rulebook. Four works come close to parts of the process. Haufe, Schiffel and Thielscher prove invariants of games written in the Game Description Language by induction with an answer set solver [59]. Chia and colleagues build a machine-readable text of 44 editions of the Laws of Cricket and measure how the rulebook grows, with no test of its logic and no replay [60]. GENSTRAT generates games with rulebooks and replays its own recorded matches to check each engine against its rulebook, with no proof assistant named [61]. Pan and colleagues learn the rules of games from play, hold the model in Lean and replay their own winning runs there [62]. None takes the published rulebook of a real game through both a proof assistant and a replay of the public record. A separate group formalizes tax forms in Lean with a repair loop driven by worked example returns [13]. Another project translates an existing policy model into Lean and logs where exact arithmetic disagrees with floating point [14]. Our replay method is the Lexifina method moved to sports. A public archive plays the role of the independent calculator.

## Game rules as data

General game playing treats rules as input to a program. The Game Description Language from Stanford states a game as logical clauses so that a player can receive rules it has never seen [15, 16]. Ludii describes games as structures of ludemes, which are named game concepts, and a later paper proves that the language can express any finite game in extensive form [17, 18]. OpenSpiel collects game implementations for reinforcement learning research [19]. These systems execute rules and search them. They do not prove theorems about them.

## Proof assistants and games

Chess has the longest record. Hurd verifies endgame databases in the HOL4 proof assistant on top of a formal model of the rules [20]. Marić, Janičić and Maliković prove an endgame strategy correct in Isabelle/HOL, [21, 22], in a development of about 12,000 lines [21]. In Lean 4 a public chess implementation exists and its authors call it incomplete [23]. A formalized tic-tac-toe proves that the board stays well formed [24]. The Lean mathematics library holds Conway's theory of combinatorial games, with Nim and a construction of games from board states [25, 26]. A newer repository redevelops that theory outside the library, and its discussion thread records a point that bears on our fifth goal. Participants note that chess has draws and that a game could go on forever unless the fifty-move rule stops it, so it does not fit a structure of terminating games [27, 28].

Adding chess sent us back to look again, and four more strands turned up. Janičić, Marić and Maliković had already compared notations for chess. They take one endgame conjecture through a C program, a constraint solver and Isabelle/HOL, and report that the proof assistant alone could express the central theorem [22]. The same endgame has a Coq treatment [43], and a Coq project verifies a generator of endgame tables for two-player games [44]. A dissertation from around 1979 axiomatizes the rules of chess in first-order logic [56]. The length of a game is settled on paper. A preprint of August 2026 argues that no game under the 2023 Laws exceeds 17,697 half-moves, and it recalls that before the amendment of 1 July 2014 cooperating players could play forever [45, 46]. Our Lean theorems on both points are weaker in the number and stronger in the checking. `COMPARISON.md` sets the Lean model beside the Laws [47, 48, 49], a Python library [50], two game description files [51, 52] and the earlier Lean library [53]. The games we replay come from the Lichess open database, which is released under CC0, and from the TCEC archive, which is released under CC BY-SA 3.0 [54, 55].

Recent Lean work reaches commercial games. One study models a trading card game and has Lean certify equilibrium claims with exact rational arithmetic [29]. Other papers check a positional game and a rule derived from the board game Risk [30, 31].

## Rules written to be formal

The Tromp-Taylor rules of Go were posted to a newsgroup by February 1995 and discussed again in 1996, and their page states simplicity as the aim of the logical rules [32]. Commentary on Go rule sets describes logical inconsistencies in the Japanese rules around certain corner positions [33]. Go therefore offers something rare. It has a formal rule set and an informal one for the same game, ready to be compared.

## Limits

Churchill, Biderman and Herrick embed a Turing machine in Magic: The Gathering, so that deciding the winner is as hard as the halting problem [34]. Our goals Terminating and DecidedBy can therefore be false for a real game, and a formalization should be able to say so.

## Model checking and game design

Game designers have used logic for playtesting since at least 2009, when Smith, Nelson and Mateas let a designer state rules and query them [35]. Later work applies model checkers to level design, to multiplayer game logic and to balance [36, 37, 38]. These tools ask whether a design behaves as intended. Our seventh goal, NoProfitableFoul, belongs to this family.

## Sports

Here the record is thin. We found models of the offside law in soccer, one built for teaching and one as an ontology that reasons over player positions [39, 40]. We found a study that parses 44 editions of the Laws of Cricket, from 1752 to 2019, into rule trees to measure how the laws grow [41]. We found legal scholarship that analyzes sports rules with the tools of a law review [42]. We did not find a proof assistant model of the NFL rulebook or of the Rules of Golf, and we did not find any sport replayed from a public archive through a formal model. That gap may reflect our search. We scope the claim to what we looked for.

## Structures that constrain a language model

A second reading of this repository starts from language models. A knowledge graph ties what a model asserts to stored facts (entries 63 to 65). A symbolic solver ties what it infers to stated premises, and Logic-LM, LINC and LeanReasoner pass the inference to a solver, a first-order prover and Lean (entries 66 to 68). Those systems are tested on short problems that carry their own premises. RuleArena and DeonticBench test models on real rules, among them the transaction rules of a basketball league and tax regulations, and report that models do poorly (entries 69 and 70). This repository supplies the content that such a solver would need for the rules of games, and checks it against the record of play. No language model is in the loop here.

The playbook file has a different neighbor. Kovash and Levitt tested the run and pass mix of professional football against game theory and found that teams pass less than they should (entry 71). The test of the first and ten menu agrees. A search found software that stores plays as structured records and found no playbook stated in a proof assistant.

## Where this repository sits

We borrow the goals from legal theory and requirements engineering. We borrow the replay from the tax work and the habit of proving closed forms from the chess and game theory literature. The combination is what we have not seen elsewhere. An official sports rulebook is read clause by clause into Lean, each goal is proved or marked open, and the model is then run against every play or hole in a public archive with each difference classified.

## Sources

1. Alchourrón and Bulygin, Normative Systems, Library of Exact Philosophy 5, Springer-Verlag, 1971. The authors summarize its ideas in Sobre el concepto de orden jurídico (On the Concept of Legal Order), Crítica 8(23), pages 3 to 23, 1976. https://critica.filosoficas.unam.mx/index.php/critica/article/view/186
2. Ratti and Rodríguez, On Coherence as a Formal Property of Normative Systems, Revus 27, pages 131 to 146, 2015. https://journals.openedition.org/revus/3291
3. Heitmeyer, Jeffords and Labaw, Automated Consistency Checking of Requirements Specifications, ACM Transactions on Software Engineering and Methodology 5(3), pages 231 to 261, 1996. https://apps.dtic.mil/sti/tr/pdf/ADA465574.pdf
4. Heitmeyer, Developing High Assurance Systems: On the Role of Software Tools, keynote slides, SAFECOMP 2003. https://groups.inf.ed.ac.uk/safecomp/Download/safecomp2003/SAFECOMP2003_Heitmeyer.PDF
5. Sergot, Sadri, Kowalski, Kriwaczek, Hammond and Cory, The British Nationality Act as a Logic Program, Communications of the ACM 29(5), pages 370 to 386, 1986. https://doi.org/10.1145/5689.5920
6. COHUBICOL, Typology of Legal Tech, entry for the British Nationality Act program, 2022. https://publications.cohubicol.com/typology/british-nationality-act-sergot-et-al-1986/
7. Merigoux, Chataing and Protzenko, Catala: A Programming Language for the Law, Proceedings of the ACM on Programming Languages 5(ICFP), article 77, 2021. https://doi.org/10.1145/3473582
8. Lawsky, Tax Law and Flexible Formalizations, University of Chicago Law Review Online, 2024. https://lawreview.uchicago.edu/online-archive/tax-law-and-flexible-formalizations
9. Marks, review of Lawsky, Limiting Inconsistencies in Legal Languages, TaxProf Blog, 29 May 2026. https://taxprofblog.aals.org/2026/05/29/ssrn-review-roundup-marks-reviews-lawskys-limiting-inconsistencies-in-legal-languages/
10. Morris, Debugging Tax Forms with Lean: Chris Bailey at ProLaLa 2022, blog post, 17 January 2022. https://gauntlet173.github.io/post/debugging_tax_forms_with_formal_verification
11. Yahya, Formalizing the US tax code, Lexifina blog, 10 November 2026. https://lexifina.com/blog/formalizing-the-us-tax-code
12. Lexifina, global-law repository with the lean-proofs folder. https://github.com/lexifina/global-law. The folder is present at commit a0e9b52 of 23 December 2026.
13. Han, Takashima, Wei, Li and Genesereth, Law And Order: Tax Law Autoformalization, arXiv preprint, 2026. https://arxiv.org/abs/2610.02792
14. lawlib, a formal library of law in Lean 4. https://github.com/than4213/lawlib. The repository asked for a login on 23 December 2026, so it is private or gone. Recheck it before citing.
15. Wikipedia, Game Description Language, read 23 December 2026. https://en.wikipedia.org/wiki/Game_Description_Language
16. Thielscher, The General Game Playing Description Language Is Universal, IJCAI 2011. https://ijcai.org/proceedings/2011/189
17. Piette, Soemers, Stephenson, Sironi, Winands and Browne, Ludii - The Ludemic General Game System, ECAI 2020. https://arxiv.org/abs/1905.05013
18. Soemers, Piette, Stephenson and Browne, The Ludii Game Description Language is Universal, IEEE Conference on Games 2024. https://arxiv.org/abs/2205.00451
19. Lanctot and coauthors, OpenSpiel: A Framework for Reinforcement Learning in Games, arXiv preprint, 2019. https://arxiv.org/abs/1908.09453
20. Hurd, Formal Verification of Chess Endgame Databases. https://gilith.com/papers/chess.pdf
21. Marić, Janičić and Maliković, Proving Correctness of a KRK Chess Endgame Strategy by Using Isabelle/HOL and Z3, CADE-25, Lecture Notes in Computer Science 9195, pages 256 to 271, 2015. https://doi.org/10.1007/978-3-319-21401-6_17
22. Janičić, Marić and Maliković, Computer-Assisted Proving of Combinatorial Conjectures Over Finite Domains: A Case Study of a Chess Conjecture, Logical Methods in Computer Science 15(1), paper 34, 2019. https://arxiv.org/abs/1801.07528
23. Chess in Lean 4. https://reservoir.lean-lang.org/@dwrensha/Chess
24. Formalized tic-tac-toe, using Lean 4. https://reservoir.lean-lang.org/@aochagavia/tic-tac-toe
25. Mathlib, Nim and the Sprague-Grundy theorem. https://leanprover-community.github.io/mathlib4_docs/Mathlib/SetTheory/Game/Nim
26. Mathlib, games described via the state of the board. https://leanprover-community.github.io/mathlib4_docs/Mathlib/SetTheory/Game/State
27. Combinatorial games in Lean. https://reservoir.lean-lang.org/@vihdzp/CombinatorialGames
28. Lean Zulip archive, Combinatorial game theory repository. https://leanprover-community.github.io/archive/stream/113488-general/topic/Combinatorial.20game.20theory.20repository.html
29. Ramos and Soria, From Rules to Nash Equilibria: A Lean 4 Case Study in Game-Theoretic Analysis of a Competitive Trading Card Game. arXiv preprint, 2026. https://arxiv.org/abs/2607.08692
30. Guan, The transversal achievement game on a square grid, arXiv preprint, 2026. https://arxiv.org/abs/2608.13501
31. Arias Noguerales, Territorial Conflict as a Cellular Automaton: Frozen Domains and Active Fronts in a Risk-Derived Local Rule, arXiv preprint, 2026. https://arxiv.org/abs/2611.34784
32. Tromp, The game of Go, with the Tromp/Taylor rules. https://tromp.github.io/go.html. Dates from the newsgroup archive at https://www.cs.cmu.edu/~wjh/go/tmp/rules/TrompTaylor.html
33. Flammenkamp, Go Rule Dialects, 1998, updated 2003. https://wwwhomes.uni-bielefeld.de/achim/go_rule_philo.html
34. Churchill, Biderman and Herrick, Magic: The Gathering Is Turing Complete, 10th International Conference on Fun with Algorithms, 2021. https://doi.org/10.4230/LIPIcs.FUN.2021.9
35. Smith, Nelson and Mateas, Computational Support for Play Testing Game Sketches, AIIDE 2009, pages 167 to 172. https://doi.org/10.1609/aiide.v5i1.12368. Author copy at https://www.kmjn.org/publications/Playtesting_AIIDE09.pdf
36. Tekik, Verifying Maze-Like Game Levels with Model Checker SPIN, M.S. thesis, Middle East Technical University, 2021. https://open.metu.edu.tr/bitstream/handle/11511/94575/qq-combined.pdf
37. Rezin, Afanasyev, Mazzara and Rivera, Model Checking in Multiplayer Games Development, AINA 2018. https://arxiv.org/abs/1712.01207
38. Kavanagh, Using Probabilistic Model Checking to Balance Games, 2021. https://theses.gla.ac.uk/82618/
39. Understanding and Applying the Offside Rule: An Empirical Modelling Approach, student paper with no author named, University of Warwick, 2011. https://warwick.ac.uk/fac/sci/dcs/research/em/publications/web-em/07/paperBeckenham.pdf
40. Soccer offside ontology project, Rensselaer, 2016. https://tw.rpi.edu/project/2016-ontology-engineering-soccer-team
41. Chia, Youn, Singer, Jeong, Kempes, Ogbunugafor, West and Holehouse, Three Centuries of the Laws of Cricket Reveal Core Principles of the Evolution of Regulatory Mechanisms, arXiv preprint, 2026. https://arxiv.org/abs/2607.05586
42. Wasserman, Football and the Infield Fly Rule, 61 UCLA Law Review Discourse 272, 2014. https://uclalawreview.org/?p=5123
43. Maliković, Čubrilo and Janičić, Formalization of a Strategy for the KRK Chess Endgame, CECIIS 2012, pages 29 to 36. https://poincare.matf.bg.ac.rs/~janicic/papers/2012-ceciis-chess.pdf
44. Marzion, Formally verified tablebase generator in Coq, blog post, 21 October 2023. https://emarzion.github.io/TB-Generator
45. Yim, The maximum length of a chess game under the 2023 FIDE Laws, August 2026. https://arxiv.org/pdf/2608.14762
46. Labelle, The longest possible chess game, and bounds on the number of possible chess games. https://wismuth.com/chess/longest-game.html
47. FIDE Laws of Chess taking effect from 1 January 2023. https://handbook.fide.com/chapter/E012023
48. FIDE Laws of Chess for competitions starting from 1 July 2014. https://handbook.fide.com/chapter/E012014
49. FIDE Laws of Chess coming into force on 1 July 2009. https://www.fide.com/FIDE/handbook/LawsOfChess.pdf
50. python-chess, version 2.0.0. https://github.com/niklasf/python-chess
51. GGP repository, file war/root/games/chess/chess.kif. https://github.com/ggp-org/ggp-repository
52. Ludii, file Common/res/lud/board/war/replacement/checkmate/chess/Chess.lud. https://github.com/Ludeme/Ludii
53. Chess.lean, the source repository behind entry 23. https://github.com/dwrensha/Chess.lean
54. Lichess open database, standard rated games of January 2013. https://database.lichess.org/
55. TCEC games master archive. https://github.com/TCEC-Chess/tcecgames
56. Filman, The Interaction of Observation and Inference, PhD dissertation, Stanford University, 1979, Stanford AI Laboratory Memo AIM-327. https://apps.dtic.mil/sti/pdfs/ADA076794.pdf
57. Yahya, Formally detecting logical errors in US law, Lexifina blog, 5 December 2026. https://lexifina.com/blog/logical-errors-in-us-law
58. than4213, Lawlib, the formal logic of law in Lean 4. https://github.com/than4213/lawlib
59. Haufe, Schiffel and Thielscher, Automated Verification of State Sequence Invariants in General Game Playing, preprint submitted to Elsevier, 11 April 2012. https://cgi.cse.unsw.edu.au/~mit/Papers/AIJ12.pdf
60. Chia, Youn, Singer, Jeong, Kempes, Ogbunugafor, West and Holehouse, Three Centuries of the Laws of Cricket Reveal Core Principles of the Evolution of Regulatory Mechanisms, arXiv:2607.05586, 2026.
61. Shadarevian, Ghods, Kenich and Kotawala, GENSTRAT: Toward a Science of Strategic Reasoning in Large Language Models, arXiv:2605.23238, version 3, 20 November 2026.
62. Pan, Yuan, Tan and Yao, Algebraic World Model: From Exploration to Proofs, arXiv:2610.40503, 2026.

All 56 entries were rechecked against publisher, repository or arXiv pages on 23 December 2026. One could not be confirmed, and its entry says so. It is entry 14, whose repository no longer loads. The author of entry 39 is not named on the paper. Descriptions of the 2026 preprints follow their abstracts. Entries 57 and 58 were added on 24 December 2026, the first from its page and the second from its repository description. Entries 59 to 62 were added on 24 December 2026 from the first 100,000 characters of each document. The journal, volume and pages of entry 59 are not confirmed.
63. Hogan and 17 coauthors, Knowledge Graphs, ACM Computing Surveys 54(4), Article 71, 2021. https://doi.org/10.1145/3447772
64. Pan, Luo, Wang, Chen, Wang and Wu, Unifying Large Language Models and Knowledge Graphs: A Roadmap, IEEE Transactions on Knowledge and Data Engineering 36(7), 2024. https://arxiv.org/abs/2306.08302
65. Sun and 8 coauthors, Think-on-Graph: Deep and Responsible Reasoning of Large Language Model on Knowledge Graph, ICLR 2024. https://arxiv.org/abs/2307.07697
66. Pan, Albalak, Wang and Wang, Logic-LM: Empowering Large Language Models with Symbolic Solvers for Faithful Logical Reasoning, Findings of EMNLP 2023. https://aclanthology.org/2023.findings-emnlp.248/
67. Olausson and 6 coauthors, LINC: A Neurosymbolic Approach for Logical Reasoning by Combining Language Models with First-Order Logic Provers, EMNLP 2023. https://aclanthology.org/2023.emnlp-main.313
68. Jiang, Fonseca and Cohen, LeanReasoner: Boosting Complex Logical Reasoning with Lean, NAACL 2024. https://arxiv.org/abs/2403.13312
69. Zhou and 6 coauthors, RuleArena: A Benchmark for Rule-Guided Reasoning with LLMs in Real-World Scenarios, ACL 2025. https://arxiv.org/abs/2412.08972
70. Dou and 6 coauthors, DeonticBench: A Benchmark for Reasoning over Rules, arXiv:2604.04443, 2026.
71. Kovash and Levitt, Professionals Do Not Play Minimax: Evidence from Major League Baseball and the National Football League, NBER Working Paper 15347, 2009. https://www.nber.org/papers/w15347
72. nflverse-data, releases pbp_participation, ftn_charting and players. https://github.com/nflverse/nflverse-data/releases
