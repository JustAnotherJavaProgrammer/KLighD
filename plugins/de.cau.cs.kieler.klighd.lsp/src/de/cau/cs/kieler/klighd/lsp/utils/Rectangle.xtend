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

import java.util.List
import de.cau.cs.kieler.klighd.kgraph.KPoint

/**
 * 
 */
class Rectangle {
    double x
    double y
    double width
    double height

    new(double x, double y, double width, double height) {
        this.x = x
        this.y = y
        this.width = width
        this.height = height
        if (width < 0) {
            this.x = x - width
            this.width = -width
        }
        if (height < 0) {
            this.y = y - height
            this.height = -height
        }
    }

    new(double x, double y, double width, double height, double xOffset, double yOffset, double scale) {
        this(x * scale + xOffset, y * scale + yOffset, width * scale, height * scale)
    }

    new(Point topLeft, Point bottomRight) {
        this(topLeft.x, topLeft.y, bottomRight.x - topLeft.x, bottomRight.y - topLeft.y)
    }

    new(Point topLeft, Point bottomRight, double xOffset, double yOffset, double scale) {
        this(topLeft.x, topLeft.y, bottomRight.x - topLeft.x, bottomRight.y - topLeft.y, xOffset, yOffset, scale)
    }

    def getX() {
        return x;
    }

    def getY() {
        return y;
    }

    def getWidth() {
        return width;
    }

    def getHeight() {
        return height;
    }

    Point topLeft_internal

    def Point getTopLeft() {
        if (topLeft_internal === null) {
            topLeft_internal = new Point(x, y)
        }
        return topLeft_internal
    }

    Point topRight_internal

    def Point getTopRight() {
        if (topRight_internal === null) {
            topRight_internal = new Point(x + width, y)
        }
        return topRight_internal
    }

    Point bottomLeft_internal

    def Point getBottomLeft() {
        if (bottomLeft_internal === null) {
            bottomLeft_internal = new Point(x, y + height)
        }
        return bottomLeft_internal
    }

    Point bottomRight_internal

    def Point getBottomRight() {
        if (bottomRight_internal === null) {
            bottomRight_internal = new Point(x + width, y + height)
        }
        return bottomRight_internal
    }

    /**
     * Whether p lies within this Rectangle
     */
    def boolean contains(Point p) {
        return p.x >= x && p.x <= (x + width) && p.y >= y && p.y <= (y + height)
    }

    /**
     * Whether r is completely contained within this Rectangle
     */
    def boolean contains(Rectangle r) {
        return contains(r.topLeft) && r.contains(r.bottomRight)
    }

    /**
     * Whether r intersects with this Rectangle
     */
    def boolean intersects(Rectangle r) {
        val x = this.topLeft.x <= r.topRight.x && r.topLeft.x <= this.topRight.x
        val y = this.topLeft.y <= r.bottomLeft.y && r.topLeft.y <= this.bottomLeft.y
        return x && y
    }

    /**
     * Whether both the width and height of this rectangle are larger than or equal to l
     */
    def boolean isAtLeast(double l) {
        return this.width >= l && this.height >= l
    }

    def static Rectangle fromPoints(List<Point> points) {
        if (points.size < 1) {
            return new Rectangle(0, 0, 0, 0)
        }
        var minX = points.get(0).x;
        var minY = points.get(0).y;
        var maxX = points.get(0).x;
        var maxY = points.get(0).y;

        for (p : points) {
            minX = Math.min(minX, p.x)
            minY = Math.min(minY, p.y)
            maxX = Math.min(maxX, p.x)
            maxY = Math.min(maxY, p.y)
        }

        return new Rectangle(new Point(minX, minY), new Point(maxX, maxY))
    }

    def static Rectangle fromKPoints(List<KPoint> points) {
        return fromKPoints(points, 0.0, 0.0, 1.0)
    }

    def static Rectangle fromKPoints(List<KPoint> points, double xOffset, double yOffset, double scale) {
        if (points.size < 1) {
            return new Rectangle(0, 0, 0, 0)
        }
        var minX = points.get(0).x;
        var minY = points.get(0).y;
        var maxX = points.get(0).x;
        var maxY = points.get(0).y;

        for (p : points) {
            minX = Math.min(minX, p.x)
            minY = Math.min(minY, p.y)
            maxX = Math.min(maxX, p.x)
            maxY = Math.min(maxY, p.y)
        }
        return new Rectangle(new Point(minX, minY), new Point(maxX, maxY), xOffset, yOffset, scale)
    }

    def static Rectangle merge(List<Rectangle> rects) {
        return merge(rects, 0.0, 0.0, 1.0)
    }

    def static Rectangle merge(List<Rectangle> rects, double xOffset, double yOffset, double scale) {
        if (rects.size < 1) {
            return new Rectangle(0, 0, 0, 0)
        }
        var minX = rects.get(0).topLeft.x;
        var minY = rects.get(0).topLeft.y;
        var maxX = rects.get(0).bottomRight.x;
        var maxY = rects.get(0).bottomRight.y;

        for (r : rects) {
            minX = Math.min(minX, r.topLeft.x)
            minY = Math.min(minY, r.topLeft.y)
            maxX = Math.max(maxX, r.bottomRight.x)
            maxY = Math.max(maxY, r.bottomRight.y)
        }

        return new Rectangle(new Point(minX, minY), new Point(maxX, maxY), xOffset, yOffset, scale)
    }

    override toString() {
        return '''
Rectangle (
    x=«x»
    y=«y»
    width=«width»
    height=«height»
)
'''
    }

}
