---
title: "Spark Jump - A Path-Finding Puzzle You Solve With Your Thumb"
date: 2026-04-26
categories: [Games, Mobile]
tags: [flutter, puzzle, hyper-casual, android, graph]
excerpt: "A graph of electric nodes. Start at the top. Reach ground at the bottom. Pick wrong and the dead end kills your charge."
featured_image: /assets/games/spark-jump-feature.png
---

## A Maze Without The Walls

**Spark Jump** turns graph traversal into an arcade game. Each level draws a fresh tree of nodes. The top node is where your spark sits. The bottom node is ground. Edges connect specific nodes - you can only hop along a drawn line. A charge bar at the top drains in real time. Hit ground before zero or the run ends.

The catch is that not every path leads anywhere. Some branches are dead ends. Some routes cost more hops than others. Pick the wrong fork and you waste charge backtracking does not exist - if you tap a node and it has no further edges, you are done.

## Why Real-Time Graphs Hit Different

Static maze puzzles let you study before you commit. Spark Jump bleeds charge while you think. So early levels train you to read the layout. Mid levels train you to read it fast. Late levels punish hesitation in raw seconds.

The visible cyan highlight on available edges from your current node lowers cognitive load. You only have to evaluate the immediate fork, not the whole graph. But as graphs grow, three-step look-ahead becomes the difference between winning and dying.

## Built In Flutter

Nodes are records with positions. Edges are stored as a `Map<int, List<int>>` from source to targets. Layout is row-based with horizontal jitter for organic feel. Tap detection iterates the node list and finds the closest within 40 pixels.

A `Ticker` advances the spark animation along the chosen edge and drains the charge. Game-over checks happen at edge-arrival.

## Try It

Source, custom icon, sound effect, release APK on GitHub. Sideload, learn the layouts, then meet level 12.
