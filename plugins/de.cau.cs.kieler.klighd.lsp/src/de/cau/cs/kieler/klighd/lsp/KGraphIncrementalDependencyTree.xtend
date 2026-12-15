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
import java.util.LinkedList
import java.util.List
import java.util.Collection
import de.cau.cs.kieler.klighd.lsp.utils.KGraphElementIdGenerator

/**
 * Graph structure for storing dependencies between {@link KGraphElement}s
 */
class KGraphIncrementalDependencyTree extends KGraphIncrementalDependencyTreeNode {
    HashMap<KGraphElement, KGraphIncrementalDependencyTreeNode> allNodes

    new(KGraphElement node) {
        super(node, null)
    }

    def recomputeBounds() {
        // Firstly, re-determine all bounds of all nodes
        // Since subtrees are not layouted individually, this should be fine
        getAllNodes.values.forEach[it.calculateOwnBounds]
        // Secondly, recursively recompute bounds
        // For simplicity, delete all previously computed bounds
        getAllNodes.values.forEach[it.internalBounds = null]
        // Then, just compute bounds for the root, the rest happens recursively
        computeBounds()

    }

    def resetMarks() {
        getAllNodes.values.forEach[it.resetMark()]
    }

    def reset() {
        recomputeBounds
        resetMarks
    }

    def getNodeForElement(KGraphElement element) {
        if (element === null) {
            return null;
        }
        var node = getAllNodes.get(element)
        if (node === null) {
            node = new KGraphIncrementalDependencyTreeNode(element, this)
        }
        return node;
    }

    def getNodeById(KGraphElementIdGenerator idGen, String id) {
        return getAllNodes.values.findFirst[idGen.getId(it.element) == id]
    }

    private def getAllNodes() {
        if (this.allNodes === null) {
            this.allNodes = new HashMap
        }
        return this.allNodes
    }

    protected def registerNode(KGraphIncrementalDependencyTreeNode node) {
        if (getAllNodes.containsKey(node.element)) {
            throw new IllegalStateException("Node for KGraphElement is already registered")
        }
        getAllNodes.put(node.element, node)
    }
}

class KGraphIncrementalDependencyTreeNode {
    protected final Set<KGraphIncrementalDependencyTreeNode> dependsOn

    protected final Set<KGraphIncrementalDependencyTreeNode> children

    protected final KGraphElement element

    final KGraphIncrementalDependencyTree root

    boolean mark = false;

    protected new(KGraphElement node, KGraphIncrementalDependencyTree root) {
        this.element = node
        if (root === null) {
            if (this instanceof KGraphIncrementalDependencyTree) {
                this.root = this as KGraphIncrementalDependencyTree;
            } else {
                this.root = null
                throw new IllegalStateException("No root supplied")
            }
        } else {
            this.root = root
        }
        this.root.registerNode(this)
        this.dependsOn = collectDependencies
        this.children = collectChildren
    }

    protected def Set<KGraphIncrementalDependencyTreeNode> collectChildren() {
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

    protected def Set<KGraphIncrementalDependencyTreeNode> collectDependencies() {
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
        return dependencies.filter[it !== null].map[root.getNodeForElement(it)].toSet()
    }

    /**
     * Returns a Set of all direct dependencies
     */
    def getDependsOn() {
        return dependsOn
    }

    /**
     * Returns a list of all direct children
     */
    def getChildren() {
        return children
    }

    /**
     * The KGraphElement represented by this node
     */
    def getElement() {
        return element
    }

    Set<KGraphIncrementalDependencyTreeNode> internalAllDependencies;

    def getAllDependencies() {
        if (internalAllDependencies === null) {
            internalAllDependencies = new HashSet
            val dependencyQueue = new LinkedList<KGraphIncrementalDependencyTreeNode>
            dependencyQueue.add(this);
            while (!dependencyQueue.empty) {
                val dep = dependencyQueue.poll()
                internalAllDependencies.addAll(dep.dependsOn)
                dependencyQueue.addAll(dep.dependsOn)
            }
        }
        return internalAllDependencies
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

    protected def calculateOwnBounds() {
        // Recursive offset calculation
        var EObject container = element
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
                xOffset *= container.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
                yOffset *= container.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
            // Inherit offsets from container
            } else {
                throw new IllegalStateException("Recursive offset calculation not supported for " +
                    container.class.name)
            }
            container = container.eContainer
        }
        if (element instanceof KShapeLayout) { // Nodes, Ports, Labels
            scale *= element.getProperty(CoreOptions.TOPDOWN_SCALE_FACTOR)
            internalOwnBounds = new Rectangle(xOffset, yOffset, element.width, element.height)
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

    protected Rectangle internalBounds = null;

    def getBounds() {
        if (internalBounds === null) {
            computeBounds()
        }
        return internalBounds
    }

    protected def void computeBounds() {
        val collectedBounds = new ArrayList<Rectangle>()
        collectedBounds.addAll(children.map[it.bounds])
        collectedBounds.add(ownBounds)
        internalBounds = Rectangle.merge(collectedBounds)
    }

    def getAllWithin(Rectangle bounds) {
        return getAllWithin(bounds, 0.0);
    }

    /**
     * Returns all Nodes within the bounds where both the height and width are at least minSize,
     * ignoring marked Nodes
     */
    def getAllWithin(Rectangle bounds, double minSize) {
        val allWithin = new ArrayList<KGraphIncrementalDependencyTreeNode>
        getAllWithin(bounds, minSize, allWithin)
        // Remove all duplicates only keeping the last occurrence of each element
        val immutableResult = allWithin.reversed.stream.distinct.toList.reversed
        allWithin.clear()
        allWithin.addAll(immutableResult)
        return allWithin
    }

    private def void getAllWithin(Rectangle bounds, double minSize, List<KGraphIncrementalDependencyTreeNode> accumulator) {
//        if (!marked && ownBounds.intersects(bounds) && ownBounds.isAtLeast(minSize)) {
//        if (!marked && this.bounds.intersects(bounds) && this.bounds.isAtLeast(minSize)) {
//            accumulator.add(this.element)
//        }
        if (this.bounds.intersects(bounds) && this.bounds.isAtLeast(minSize)) {
            if (!marked) {
                accumulator.add(this)
            }
            // Don't go deeper for edges
//            if (!(element instanceof KEdgeLayout)) {
            if (element instanceof KNode) {
                children.forEach[getAllWithin(bounds, minSize, accumulator)]
            }
        }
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

    /**
     * Returns true if this Node depends on the other Node.
     * This method does take transitive dependencies into account.
     * This method defines a partial order over Nodes. (Exception: a < a does NOT hold)
     */
    def boolean dependsOn(KGraphIncrementalDependencyTreeNode other) {
//        val dependencyQueue = new LinkedList<KGraphIncrementalDependencyTreeNode>
//        dependencyQueue.addAll(this.dependsOn);
//        while (!dependencyQueue.empty) {
//            val dep = dependencyQueue.poll()
//            if (dep === other) {
//                return true
//            }
//            dependencyQueue.addAll(dep.dependsOn)
//        }
//        return false
        return this.allDependencies.contains(other)
    }

    def getThisAndMissingDependencies() {
        val deps = new LinkedList
        val queue = new LinkedList
        queue.add(this)
        while (!queue.empty) {
            val node = queue.poll
            if (!node.marked) {
                deps.addFirst(node)
                queue.addAll(node.dependsOn)
            }
        }
        return deps
    }

    /**
     * Calculates a list of all roots in a list of Nodes
     * <br><br>
     * This function makes a number of assumptions about the provided List:<br>
     * 1. It follows the order defined by dependsOn<br>
     * 2. If a Node is included in the list, it is either a root or an uninterrupted chain of parent nodes is contained
     *      in the List up to a root<br>
     * 3. There are no duplicates in the List. If there are, there might be duplicate roots.
     * <br><br>
     * Be careful!
     */
    def static determineRoots(List<KGraphIncrementalDependencyTreeNode> nodes) {
        val roots = new ArrayList<KGraphIncrementalDependencyTreeNode>
        nodes.forEach [ node |
            // if the Node depends on none of the already found roots...
            if (roots.forall[root|!node.dependsOn(root)]) {
                // ... it must be a root as well.
                roots.add(node)
            }
        ]
        return roots
    }

    /**
     * Groups the nodes with the roots which they depend on<br>
     * A node will be grouped with the last root that it depends on.<br>
     * WARNING: This function will modify the list of nodes.
     */
    def static groupByRoot(List<KGraphIncrementalDependencyTreeNode> roots,
        List<KGraphIncrementalDependencyTreeNode> nodes) {
        val ArrayList<KGraphIncrementalDependencyTreeNode>[] groups = newArrayOfSize(roots.size)
        nodes.removeAll(roots)
        for (var i = groups.length - 1; i >= 0; i--) {
            val root = roots.get(i)
            val group = new ArrayList<KGraphIncrementalDependencyTreeNode>
            group.add(root)
            nodes.forEach [
                if (it.dependsOn(root)) {
                    group.add(it)
                }
            ]
            nodes.removeAll(group)
            groups.set(i, group)
        }
        if (!nodes.empty) {
            System.out.println("WARNING: Not all nodes have been grouped.")
        }
        return groups
    }

    def static markAll(Collection<KGraphIncrementalDependencyTreeNode> nodes) {
        nodes.forEach[it.mark()]
    }

}
