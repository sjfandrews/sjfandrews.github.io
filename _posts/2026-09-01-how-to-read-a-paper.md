---
layout: post
title: "What 10,000 Papers Taught Me About Reading"
date: 2026-09-01 12:00:00 +1000
display_offset: "+10:00"
description: "How I decide which papers to skim and which to read closely, from discovery and triage to close reading."
tags: [blog, field-notes, research-life, reading]
_styles: |
  .post-header, #markdown-content > :not(figure), #library-map figcaption {
    max-width: 44rem;
    margin-inline: auto;
  }
  .post-header .post-tags { margin-bottom: 1.6rem; }
  .post-title { font-size: clamp(1.9rem, 4.6vw, 2.65rem); line-height: 1.15; text-wrap: balance; }
  #markdown-content {
    counter-reset: stage;
    --reading-accent: color-mix(in srgb, var(--global-theme-color) 72%, var(--global-text-color));
  }
  #markdown-content a { color: var(--reading-accent); text-underline-offset: .16em; }
  #markdown-content p > a:not(.only-light, .only-dark) { text-decoration: underline; text-decoration-thickness: 1px; }
  #markdown-content p a:hover { text-decoration-thickness: 2px; }
  #markdown-content .footnote { font-weight: 600; font-size: .8rem; padding-inline: .12rem; }
  #markdown-content > p { font-size: 1.075rem; line-height: 1.68; margin-bottom: 1.15em; text-wrap: pretty; }
  #markdown-content :is(h2, h3, figure, sup, .footnotes li) { scroll-margin-top: 5rem; }
  #markdown-content h2 { margin-top: 2.75rem; margin-bottom: 1rem; font-size: clamp(1.55rem, 4vw, 1.95rem); text-wrap: balance; }
  #markdown-content h3 { margin-top: 2rem; margin-bottom: .65rem; font-size: 1.35rem; font-weight: 500; }
  #markdown-content h3::before {
    counter-increment: stage;
    content: counter(stage, decimal-leading-zero);
    color: var(--reading-accent);
    font-size: .85em;
    margin-right: .6rem;
  }
  #markdown-content .preprint, #library-map figcaption, #markdown-content .footnotes {
    font-size: .94rem;
    line-height: 1.55;
    overflow-wrap: anywhere;
  }
  #markdown-content .preprint {
    text-wrap: balance;
    border-left: 3px solid var(--global-theme-color);
    padding: .15rem 0 .15rem 1rem;
    margin-bottom: 1.75rem;
  }
  #markdown-content .preprint a { display: inline-block; max-width: 100%; }
  #library-map { margin: 2rem auto; }
  #library-map img { display: block; width: 100%; height: auto; cursor: zoom-in; }
  #library-map figcaption { margin-top: .9rem; border-top: 1px solid var(--global-divider-color); padding-top: .8rem; }
  #markdown-content #footnotes { border-top: 1px solid var(--global-divider-color); padding-top: 1.4rem; font-size: 1.35rem; }
  #markdown-content .footnotes ol { padding-left: 1.5rem; }
  #markdown-content .footnotes li { padding-left: .25rem; margin-bottom: 1rem; }
  #markdown-content .footnotes li::marker { color: var(--reading-accent); font-weight: 500; }
---

This is a preprint of an article published in *Nature*. The final authenticated version is available online at: [https://doi.org/10.1038/d41586-026-02119-x](https://doi.org/10.1038/d41586-026-02119-x)
{: .preprint}

In the 13 years since I began my PhD, I have added 10,000 papers to my reference manager. They span Alzheimer’s disease, genetics, biostatistics, epidemiology, the philosophy of science and more ([Figure 1](#library-map)). Some taught me the contours of my field, including the questions already asked, the methods used to answer them, and the problems still unresolved. Others pulled me outward, toward fields with different assumptions, methods and ways of seeing a problem.

Early in my PhD, I thought I needed to read every paper closely and critically, especially if I planned to cite it. That belief turned my reference manager into an ever-expanding to-read list. I quickly learned that I could not read every paper closely. Part of my development as a scientist has been learning to read selectively, at the depth required for the task in front of me.

<figure id="library-map" markdown="1">
<a class="only-light" href="/assets/img/blog/reading-10000-papers-light.svg"><img src="/assets/img/blog/reading-10000-papers-light.svg" alt="Map of 9,989 saved papers grouped into 26 topics, including Alzheimer’s genetics, dementia risk, mitochondria, statistical methods and research careers." width="1900" height="1290" loading="lazy"></a>
<a class="only-dark" href="/assets/img/blog/reading-10000-papers-dark.svg"><img src="/assets/img/blog/reading-10000-papers-dark.svg" alt="Map of 9,989 saved papers grouped into 26 topics, including Alzheimer’s genetics, dementia risk, mitochondria, statistical methods and research careers." width="1900" height="1290" loading="lazy"></a>

<figcaption markdown="span">**Figure 1. A map of the 9,989 papers in my ReadCube library.** Each dot represents one paper. I used similarities in titles and available abstracts to group the papers into 26 topics.[^library-map-methods] The two largest clusters cover Alzheimer’s genetics (779 papers) and research practice and scientific careers (777 papers).</figcaption>
</figure>

Large language models now make it easier to search, summarize, and sort through an exponentially growing literature. But the [rise of hallucinated citations](https://www.nature.com/articles/d41586-026-00748-w) in AI-assisted manuscripts exposes a newer version of an older problem.[^citation-fabrication]

Scientists have long cited papers they have not read carefully, misunderstood, or inherited from another reference list. AI did not create unread citations, but it has accelerated their spread and made the consequences harder to ignore. Recent controversies, including [arXiv’s penalties for fabricated references](https://www.nature.com/articles/d41586-026-01595-5) and debate over whether scientists should read every paper they cite closely, return me to the lesson I first learned during my PhD. Not every paper requires the same kind of attention.

## Reading is not one activity

I have come to think of reading not as a single activity, but as a set of decisions about purpose, relevance and depth. For me, those decisions usually fall into four stages: [discovery](#discovery), [triage](#triage), [skimming](#skimming), and [close reading](#close-reading).

### Discovery

Many papers I read reach me before I go looking for them. Each morning, I check an RSS feed that pulls from 35 journals, giving me a regular view of what is being published across my main areas of interest. Newsletters, citation alerts and recommendations from colleagues serve a similar function, while social media can also reveal which papers are gaining attention across a broader scientific community.

Active discovery, in contrast, begins with a specific research question or search strategy. Traditionally, this has meant using keywords or search terms in bibliographic databases such as PubMed or Google Scholar, and following citations from relevant articles. AI tools now add another route. They can identify potentially relevant papers across databases and the wider web without formal search terms, although they can be limited by database access.

### Triage

Discovery produces far more papers than I can read. My RSS feed alone surfaces dozens of papers a day, and a broad PubMed search can return hundreds more. I use titles, abstracts, and relevance to current projects to decide [which papers to ignore, save or move closer to active work](https://www.nature.com/articles/d41586-025-02867-2).

Interesting papers that are not immediately useful go into my reference manager, tagged by topic so I can find them later. Papers that matter now move into a grant outline, manuscript draft, teaching slide deck or project note.

AI can help at this stage by evaluating a paper’s content with my current research questions and flagging whether it is relevant. But triage is only a first filter. Papers that pass it still need to be skimmed before I decide how much attention they deserve.

### Skimming

Once a paper passes triage, I skim it to build a quick, high-level understanding. The goal is not to gain an in-depth understanding of the article, but to identify the research question, main assumptions, and key findings. I use the paper’s structure to guide my reading, focusing on subsection headings, topic sentences, the introduction, and the conclusion.

Skimming is especially useful for papers outside my field, where I need the main idea without the time for close reading. If I am looking for a paper to support a specific claim, skimming helps me locate the relevant passage and determine whether the article supports the statement I want to make. It helps me check citations in published articles or verify claims made in AI-generated summaries. At this point, I decide whether the paper deserves deeper attention.

### Close reading

For papers I need for research, grant writing, or teaching, I read more actively, though the depth still depends on my goal. At the shallow end, close reading may mean understanding the research question, study design, main findings and interpretation enough to explain to someone else.

For others, I need to work through the methods, results, figures, tables, and supplementary materials closely enough to [judge whether the evidence supports the claims](https://www.nature.com/articles/d41586-026-01209-0). I ask how the data were generated, whether the analyses support the conclusions, what assumptions the authors made, and where the limitations matter. I also try to separate what the results show from how the authors interpret them.

Close reading often pushes me back into the literature to understand unfamiliar methods, verify claims, and place the paper in the broader field. AI can help clarify difficult concepts or respond to my own summaries by identifying gaps in my understanding.

At this stage I also start taking detailed notes to record the claims I might cite, the methods I might adapt, the limitations I need to remember, and the questions the paper leaves open. Linking these notes together helps me move from reading individual papers to synthesizing the literature, developing ideas, and identifying new research questions. This level of reading can take several hours. The key is recognizing when a paper deserves that time.

## Beyond the to-read list

With the exponential growth of scientific publications, keeping up with the literature can feel impossible. AI tools can make the process more manageable by helping identify papers, extract key points, summarize findings, and connect notes across projects. But they can also deepen the efficiency trap, the belief that if we search faster, summarize faster, and organize better, we might finally catch up. They will not.

There is an inexhaustible supply of papers worth reading, and every paper we finish will be replaced by another that could be added to the list.

The 10,000 papers in my reference manager are not 10,000 papers I have read. They are a map of my scientific interests, made up of papers I have read closely, papers I have skimmed, papers saved for future projects, and papers attached to questions I may never pursue. The goal is not to read everything, but to identify what matters, let other papers pass by, and read the papers that count to the depth our purpose requires.

## Footnotes

[^citation-fabrication]: *Update, December 2026.* In [a September 2023 study](https://www.nature.com/articles/s41598-023-41032-5), GPT-3.5 invented 55% of the references it supplied for short literature reviews. In their preprint [*The Shelf Life of LLM Findings*](https://arxiv.org/abs/2612.14811), Owen Queen and James Zou repeated the prompts with newer models. They estimated that the fabrication rate had fallen to 11% or less by April 2026, about 32 months later (Table 10, C11). Rates varied widely by model. The study measured what models generated in response to those prompts, leaving open how often fabricated references make it into published papers.

[^library-map-methods]: I adapted the [SciSciNet workflow](https://github.com/resci-org/sciscinet_v2_specter3) to map my July 2026 ReadCube library. I used [SPECTER3-Base](https://huggingface.co/allenai/specter3-base) to represent each paper by its title and abstract, or by its title alone for 722 records. I linked each paper to its 15 closest matches by cosine similarity, grouped the network with the Leiden algorithm and used t-SNE to place the dots. I named the 26 clusters by their main topics.
