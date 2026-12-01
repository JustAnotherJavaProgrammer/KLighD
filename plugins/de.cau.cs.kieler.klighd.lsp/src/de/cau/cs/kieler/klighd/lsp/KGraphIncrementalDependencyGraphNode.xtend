/*
 * KIELER - Kiel Integrated Environment for Layout Eclipse RichClient
 * 
 * http://rtsys.informatik.uni-kiel.de/kieler
 * 
 * Copyright ${year} by
 * + Kiel University
 *   + Department of Computer Science
 *     + Real-Time and Embedded Systems Group
 * 
 * This code is provided under the terms of the Eclipse Public License (EPL).
 */
package de.cau.cs.kieler.klighd.lsp

import de.cau.cs.kieler.klighd.kgraph.KGraphElement
import java.util.Set
import java.util.HashSet
import de.cau.cs.kieler.klighd.kgraph.KNode
import de.cau.cs.kieler.klighd.kgraph.KEdge
import de.cau.cs.kieler.klighd.kgraph.KPort
import java.util.HashMap
import de.cau.cs.kieler.klighd.kgraph.KLabel
import de.cau.cs.kieler.klighd.kgraph.KShapeLayout
import de.cau.cs.kieler.klighd.kgraph.KEdgeLayout
import de.cau.cs.kieler.klighd.lsp.utils.Rectangle
import de.cau.cs.kieler.klighd.kgraph.KPoint
import java.util.ArrayList
import org.eclipse.emf.ecore.EObject
import org.eclipse.elk.core.options.CoreOptions

/**
 * Graph structure for storing dependencies between {@link KGraphElement}s
 */
class KGraphIncrementalDependencyGraphNode {
    final Set<KGraphIncrementalDependencyGraphNode> dependsOn

    final Set<KGraphIncrementalDependencyGraphNode> children

    final KGraphElement element;

    final HashMap<KGraphElement, KGraphIncrementalDependencyGraphNode> allNodes
    final KGraphIncrementalDependencyGraphNode root
    
    boolean mark = false;

    new(KGraphElement node) {
        this.element = node
        this.root = this
        this.allNodes = new HashMap
        allNodes.put(this.element, this)
        this.dependsOn = collectDependencies;
        this.children = collectChildren
    }

    private new(KGraphElement node, KGraphIncrementalDependencyGraphNode root) {
        this.element = node
        this.root = root
        this.allNodes = null
        root.registerNode(this)
        this.children = collectChildren
        this.dependsOn = collectDependencies
    }

    private def Set<KGraphIncrementalDependencyGraphNode> collectChildren() {
        val childElements = new HashSet
        if (element instanceof KNode) {
            childElements.addAll(element.children)
            childElements.addAll(element.outgoingEdges)
            childElements.addAll(element.incomingEdges)
            childElements.addAll(element.ports)
            childElements.addAll(element.labels)
        } else if (element instanceof KEdge) {
            childElements.addAll(element.labels)
        } else if (element instanceof KPort) {
            childElements.addAll(element.labels)
        }
        return childElements.map[root.getNodeForElement(it)].toSet()
    }

    private def Set<KGraphIncrementalDependencyGraphNode> collectDependencies() {
        val dependencies = new HashSet
//        if(root === this) {
//            return dependencies
//        }
        if (element instanceof KNode) {
            dependencies.add(element.parent)
        } else if (element instanceof KEdge) {
            dependencies.add(element.source) // For KGraph, source is container of edge
            dependencies.add(element.target)
        } else if (element instanceof KPort) {
            dependencies.add(element.node)
        } else if (element instanceof KLabel) {
            dependencies.add(element.parent)
        }
        return dependencies.map[root.getNodeForElement(it)].toSet()
    }

    def getDependsOn() {
        return dependsOn
    }

    def getChildren() {
        return children
    }

    def getElement() {
        return element
    }

    Rectangle internalOwnBounds = null;

    /**
     * Obtain a Rectangle entirely containing the element represented by this node
     */
    def getOwnBounds() {
        if (internalOwnBounds === null) {
            calculateOwnBounds()
        }
        return internalOwnBounds
    }

    private def calculateOwnBounds() {
        // Recursive offset calculation
        var EObject container = element.eContainer
        var double xOffset = 0.0;
        var double yOffset = 0.0;
        var double scale = 1.0;
        while (container !== null) {
            if (container instanceof KShapeLayout) {
                val localScale = container.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
                xOffset += container.xpos
                yOffset += container.ypos
                xOffset *= localScale
                yOffset *= localScale
                scale *= localScale
            } else if (container instanceof KEdgeLayout) {
                scale *= container.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
            // Inherit offsets from container
            } else {
                throw new IllegalStateException("Recursive offset calculation not supported for " +
                    container.class.name)
            }
            container = container.eContainer
        }
        if (element instanceof KShapeLayout) { // Nodes, Ports, Labels
            scale *= element.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
            internalOwnBounds = new Rectangle(element.xpos, element.ypos, element.width, element.height)
        } else if (element instanceof KEdgeLayout) { // Edges
            scale *= element.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
            val availablePoints = new ArrayList<KPoint>(element.bendPoints)
            availablePoints.add(element.sourcePoint)
            availablePoints.add(element.targetPoint)
            internalOwnBounds = Rectangle.fromKPoints(availablePoints, xOffset, yOffset, scale)
        } else {
            throw new IllegalStateException("Bounds calculation not supported for " + element.class.name)
        }
    }

    Rectangle internalBounds = null;

    def getBounds() {
        if(internalBounds === null) {
            computeBounds()
        }
        return internalBounds
    }

    def recomputeBounds() {
        if (allNodes === null || root !== this) {
            throw new IllegalStateException("Node is not root")
        }
        // Firstly, re-determine all bounds of all nodes
        // Since subtrees are not layouted individually, this should be fine
        allNodes.values.forEach[it.calculateOwnBounds]
        // Secondly, recursively recompute bounds
        // For simplicity, delete all previously computed bounds
        allNodes.values.forEach[it.internalBounds = null]
        // Then, just compute bounds for the root, the rest happens recursively
        computeBounds()

    }

    private def void computeBounds() {
        val collectedBounds = new ArrayList<Rectangle>()
        collectedBounds.addAll(children.map[it.bounds])
        collectedBounds.add(ownBounds)
        internalBounds = Rectangle.merge(collectedBounds)
    }

    def resetMarks() {
        allNodes.values.forEach[it.resetMark()]
    }
    
    def resetMark() {
        this.mark = false;
    }
    
    def mark() {
        this.mark = true;
    }
    
    def boolean isMarked() {
        return this.mark;
    }

    def reset() {
        recomputeBounds
        resetMarks
    }
    
    def getAllWithin(Rectangle bounds, double minSize) {
        val allWithin = new HashSet<KGraphElement>
        getAllWithin(bounds, minSize, allWithin)
        return allWithin
    }
    
    private def void getAllWithin(Rectangle bounds, double minSize, Set<KGraphElement> accumulator) {
        if(!marked && ownBounds.intersects(bounds) && ownBounds.isAtLeast(minSize)) {
            accumulator.add(this.element)
        }
        if(this.bounds.intersects(bounds) && this.bounds.isAtLeast(minSize)) {
            // Don't go deeper for edges
            if(!(element instanceof KEdgeLayout)) {
                children.forEach[getAllWithin(bounds, minSize, accumulator)]
            }
        }
    }
    
    def getAllWithin(Rectangle bounds) {
        return getAllWithin(bounds, 0.0);
    }

    private def getNodeForElement(KGraphElement element) {
        if (allNodes === null || root !== this) {
            throw new IllegalStateException("Node is not root")
        }
        var node = allNodes.get(element)
        if (node === null) {
            node = new KGraphIncrementalDependencyGraphNode(element, this)
        }
        return node;
    }

    private def registerNode(KGraphIncrementalDependencyGraphNode node) {
        if (allNodes.containsKey(node.element)) {
            throw new IllegalStateException("Node for KGraphElement is already registered")
        }
        allNodes.put(node.element, node)
    }
}
