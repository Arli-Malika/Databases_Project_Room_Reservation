"""
StudyRoom AUCA - small Flask application that shows the database working.

All business rules (capacity, time slots, roles, weekly limits) live in
PostgreSQL (see sql/05_views_functions_triggers.sql). The app only calls
the database and shows its answers, including the error messages produced
by the triggers.

Configuration comes from environment variables (see .env.example).
"""
import os
from datetime import date, timedelta

import psycopg
from flask import Flask, flash, redirect, render_template, request, session, url_for
from psycopg.rows import dict_row

app = Flask(__name__)
app.secret_key = os.environ.get("FLASK_SECRET_KEY", "dev-only-change-me")

# The vulnerable demo page works only when this flag is explicitly turned on
DEMO_VULNERABLE = os.environ.get("DEMO_VULNERABLE") == "1"


# --------------------------------------------------------------------------
# Database helpers
# --------------------------------------------------------------------------
def connect():
    """Open a new connection using environment variables."""
    return psycopg.connect(
        host=os.environ.get("DB_HOST", "localhost"),
        port=os.environ.get("DB_PORT", "5432"),
        dbname=os.environ.get("DB_NAME", "study_rooms_db"),
        user=os.environ.get("DB_USER", "app_user"),
        password=os.environ.get("DB_PASSWORD", ""),
        row_factory=dict_row,
    )


def query(sql, params=None):
    """Run a SELECT and return all rows as a list of dicts."""
    with connect() as conn:
        return conn.execute(sql, params).fetchall()


def db_message(error):
    """Short human-readable text of a database error (e.g. trigger message)."""
    return error.diag.message_primary or str(error)


def current_user():
    """The user chosen on the login page (demo login, no passwords)."""
    user_id = session.get("user_id")
    if user_id is None:
        return None
    rows = query(
        """SELECT u.user_id, u.full_name, r.role_name
           FROM users u JOIN roles r ON r.role_id = u.role_id
           WHERE u.user_id = %s""",
        (user_id,),
    )
    return rows[0] if rows else None


@app.context_processor
def inject_globals():
    return {"me": current_user() if "user_id" in session else None}


# --------------------------------------------------------------------------
# Login (demo: pick a user)
# --------------------------------------------------------------------------
@app.route("/", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        session["user_id"] = int(request.form["user_id"])
        return redirect(url_for("rooms"))
    users = query(
        """SELECT u.user_id, u.full_name, r.role_name
           FROM users u JOIN roles r ON r.role_id = u.role_id
           WHERE u.is_active ORDER BY r.role_level DESC, u.full_name"""
    )
    return render_template("login.html", users=users)


# --------------------------------------------------------------------------
# Find a room and book it
# --------------------------------------------------------------------------
@app.route("/rooms")
def rooms():
    if "user_id" not in session:
        return redirect(url_for("login"))

    slots = query("SELECT slot_id, start_time, end_time FROM time_slots ORDER BY start_time")
    chosen_date = request.args.get("date", str(date.today() + timedelta(days=1)))
    slot_id = request.args.get("slot_id", type=int)
    min_capacity = request.args.get("capacity", default=1, type=int)

    free_rooms = []
    if slot_id:
        # The database function does the work (NOT EXISTS, role check, hours)
        free_rooms = query(
            "SELECT * FROM get_free_rooms(%s, %s, %s, %s)",
            (chosen_date, slot_id, min_capacity, session["user_id"]),
        )
    return render_template(
        "rooms.html", slots=slots, free_rooms=free_rooms,
        chosen_date=chosen_date, slot_id=slot_id, min_capacity=min_capacity,
    )


@app.route("/book", methods=["POST"])
def book():
    if "user_id" not in session:
        return redirect(url_for("login"))
    try:
        with connect() as conn:
            reservation_id = conn.execute(
                "SELECT book_room(%s, %s, %s, %s, %s, %s) AS id",
                (
                    session["user_id"],
                    request.form["room_id"],
                    request.form["slot_id"],
                    request.form["date"],
                    request.form["attendees"],
                    request.form.get("purpose") or None,
                ),
            ).fetchone()["id"]
        flash(f"Booking #{reservation_id} confirmed.", "ok")
        return redirect(url_for("my_bookings"))
    except psycopg.Error as error:
        # Triggers/constraints reject bad bookings; show the reason
        flash(db_message(error), "error")
        return redirect(url_for("rooms", date=request.form["date"],
                                slot_id=request.form["slot_id"]))


# --------------------------------------------------------------------------
# My bookings
# --------------------------------------------------------------------------
@app.route("/my")
def my_bookings():
    if "user_id" not in session:
        return redirect(url_for("login"))
    bookings = query(
        """SELECT reservation_id, booking_date, start_time, end_time,
                  building_name, room_number, attendees, purpose, status
           FROM v_reservation_details
           WHERE user_id = %s
           ORDER BY booking_date DESC, start_time""",
        (session["user_id"],),
    )
    return render_template("my_bookings.html", bookings=bookings)


@app.route("/cancel/<int:reservation_id>", methods=["POST"])
def cancel(reservation_id):
    try:
        with connect() as conn:
            conn.execute("SELECT cancel_reservation(%s, %s)",
                         (reservation_id, session["user_id"]))
        flash(f"Booking #{reservation_id} cancelled.", "ok")
    except psycopg.Error as error:
        flash(db_message(error), "error")
    return redirect(url_for("my_bookings"))


# --------------------------------------------------------------------------
# Admin dashboard (aggregates and window functions)
# --------------------------------------------------------------------------
@app.route("/dashboard")
def dashboard():
    user = current_user()
    if user is None or user["role_name"] != "admin":
        flash("The dashboard is available for admins only.", "error")
        return redirect(url_for("login"))

    room_load = query(
        """SELECT b.building_name, r.room_number, r.capacity,
                  COUNT(rs.reservation_id) AS bookings,
                  ROUND(AVG(rs.attendees) * 100.0 / r.capacity, 0) AS fill_percent
           FROM rooms r
           JOIN buildings b ON b.building_id = r.building_id
           LEFT JOIN reservations rs ON rs.room_id = r.room_id
                                    AND rs.status <> 'cancelled'
           GROUP BY b.building_name, r.room_number, r.capacity
           ORDER BY bookings DESC, r.room_number"""
    )
    top_users = query(
        """SELECT full_name, bookings, RANK() OVER (ORDER BY bookings DESC) AS rank
           FROM (SELECT u.full_name, COUNT(*) AS bookings
                 FROM reservations rs JOIN users u ON u.user_id = rs.user_id
                 WHERE rs.status <> 'cancelled'
                 GROUP BY u.full_name) t
           ORDER BY rank, full_name LIMIT 5"""
    )
    peak_slots = query(
        """SELECT ts.start_time, ts.end_time, COUNT(*) AS bookings
           FROM reservations rs JOIN time_slots ts ON ts.slot_id = rs.slot_id
           WHERE rs.status <> 'cancelled'
           GROUP BY ts.start_time, ts.end_time
           ORDER BY bookings DESC, ts.start_time"""
    )
    return render_template("dashboard.html", room_load=room_load,
                           top_users=top_users, peak_slots=peak_slots)


# --------------------------------------------------------------------------
# SQL injection demonstration: the same search written two ways
# --------------------------------------------------------------------------
def search_vulnerable(user_id, text):
    """BAD: user input is glued into the SQL text. Never do this."""
    sql = (
        "SELECT reservation_id, full_name, purpose, status "
        "FROM v_reservation_details "
        f"WHERE user_id = {int(user_id)} AND purpose ILIKE '%{text}%'"
    )
    return sql, query(sql)


def search_safe(user_id, text):
    """GOOD: a parameterised query. The text is data, never SQL."""
    sql = (
        "SELECT reservation_id, full_name, purpose, status "
        "FROM v_reservation_details "
        "WHERE user_id = %s AND purpose ILIKE %s"
    )
    return sql, query(sql, (user_id, f"%{text}%"))


@app.route("/sqli", methods=["GET", "POST"])
def sqli_demo():
    if "user_id" not in session:
        return redirect(url_for("login"))

    text = request.form.get("q", "")
    result = {"vulnerable": None, "safe": None}
    if request.method == "POST":
        for mode, search in (("vulnerable", search_vulnerable), ("safe", search_safe)):
            if mode == "vulnerable" and not DEMO_VULNERABLE:
                result[mode] = {"sql": "", "rows": [],
                                "error": "Disabled. Start the app with DEMO_VULNERABLE=1."}
                continue
            try:
                sql, rows = search(session["user_id"], text)
                result[mode] = {"sql": sql, "rows": rows, "error": None}
            except psycopg.Error as error:
                result[mode] = {"sql": "", "rows": [], "error": db_message(error)}
    return render_template("sqli.html", text=text, result=result,
                           db_user=os.environ.get("DB_USER", "app_user"))


if __name__ == "__main__":
    app.run(debug=False)
