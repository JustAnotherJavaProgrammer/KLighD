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
package de.cau.cs.kieler.klighd.lsp.utils

/**
 * 
 */
class Point {
    double x
    double y

    new(double x, double y) {
        this.x = x;
        this.y = y;
    }

    def getX() {
        return x;
    }

    def getY() {
        return y;
    }

    override equals(Object other) {
        if (this === other) {
            return true;
        }
        if (other === null || getClass() != other.getClass()) {
            return false
        }
        val other_point = other as Point
        return this.x === other_point.x && this.y === other_point.y;
    }
}
