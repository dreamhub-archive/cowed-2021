#define DB_HOST "localhost:3306"
#define DB_NAME "cowed_game"
#define DB_USER "cowed"
#define DB_PASS "7cssuC53jJ6Nef6L"
#define SITE_URL "http://www.cowed.org/byond/alog.dmb"

var/list/developers = list("androiddata", "w12w", "reinemans")
proc
	type2text(type)
		if(type == "adminhelp") return "help"
		if(type == "gmsay") return "gm"
		return type
	ParseMessage(t)
		var/list/L = list("http://", "ftp://", "byond://", "https://")
		for(var/element in L)
			var
				pos = findtext(t, element)
				end
			while(pos)
				end = findtext(t, " ", pos)
				if(end)
					var
						A = copytext(t, 1, pos)
						B = copytext(t, pos, end)
						C = copytext(t, end)
					B = "<a href=\"[B]\" target=\"_blank\">[B]</a>"
					t = "[A][B][C]"

					pos = findtext(t, element, end)
				else
					var
						A = copytext(t, 1, pos)
						B = copytext(t, pos)
					B = "<a href=\"[B]\" target=\"_blank\">[B]</a>"
					t = "[A][B]"
					break
		return t

CGI/Topic(href, href_list[])
	if(href == "logout")
		Logout(SITE_URL)
		return

	usr << {"<html>
	<head>
		<title>Administrator Log</title>
		<style type="text/css">
			body {
				font-family: Verdana, Arial;
				font-size: 12px;
			}
			td {
				font-size: 12px;
				border: 1px solid #000000;
				padding: 4px;
			}
		</style>
	</head>
	<body>"}

	var/DBConnection/handle = new
	if(!handle.Connect("dbi:mysql:[DB_NAME]:[DB_HOST]:[DB_PORT]",DB_USER,DB_PASS))
		usr << "Could not connect to MySQL database."
		return

	var/DBQuery/qry
	if(!(usr.ckey in developers))
		qry = handle.NewQuery()
		if(!qry.Execute("SELECT `rank` FROM `c_admins` WHERE `ckey`='[usr.ckey]'"))
			usr << "<p>Failed to execute SQL query:<br />SELECT `rank` FROM `admins` WHERE `ckey`='[usr.ckey]'</p><p>[qry.ErrorMsg()]</p>"
			return

		if(!qry || !qry.RowCount())
			if(usr.ckey == "guest") Login(SITE_URL)
			else
				usr << "You are not an administrator! <a href=\"?logout\">Try again.</a>"
			return

	if(href_list["log"] == "chat")
		var/sql = "SELECT `key`,`name`,`message`,`m_type`,`date`,`time` FROM `c_chat_log`"

		var/list/where = list()
		if(href_list["player"])
			where += "`key`=[handle.Quote(href_list["player"])]"
		if(href_list["type"])
			where += "`m_type`=[handle.Quote(href_list["type"])]"
		if(href_list["date"])
			where += "`date`='[text2num(href_list["date"])]'"
		if(where && where.len)
			sql += " WHERE "
			var/i = 0
			for(var/query in where)
				sql += query
				if(++i != where.len)
					sql += " AND "

		sql += " ORDER BY `id` ASC"

		var/page = 0
		if("p" in href_list) page = text2num(href_list["p"])
		else
			//find the last page
			qry = handle.NewQuery()
			if(!qry.Execute("SELECT COUNT(`id`) FROM `c_chat_log`"))
				usr << "<p>Failed to execute SQL query:<br />[sql]</p><p>[qry.ErrorMsg()]</p>"
				return
			if(qry && qry.NextRow())
				var/count = text2num(qry.item[1])
				page = count / 150
		page = round(page)
		if(page < 0) page = 0

		sql += " LIMIT [(page * 150)],150;"
		qry = handle.NewQuery()
		if(!qry.Execute(sql))
			usr << "<p>Failed to execute SQL query:<br />[sql]</p><p>[qry.ErrorMsg()]</p>"
			return

		if(qry && qry.RowCount())
			usr << "Page #[page+1]"
			if(href_list["player"] || href_list["type"])
				usr << " (filtering on "
				if(href_list["player"])
					usr << "[href_list["player"]]'s messages"
					if(href_list["type"]) usr << " and "
				if(href_list["type"]) usr << "the [type2text(href_list["type"])] channel"
			usr << {" - <a href="?log=chat&p=[page-1]&player=[href_list["player"]]&type=[href_list["type"]]&date=[href_list["date"]]">Prev</a> &middot; <a href="?log=chat&p=[page+1]&player=[href_list["player"]]&type=[href_list["type"]]&date=[href_list["date"]]">Next</a>"}
			if(page || href_list["player"] || href_list["type"] || href_list["date"]) usr << " &middot; <a href=\"alog.dmb?log=chat\">Reset</a>"
			usr << " &middot; <a href=\"alog.dmb\">Switch to admin log</a>"
			usr << {"<br />
			<table>
				<thead>
					[!href_list["player"] ? "<th>Key</th>":]
					[!href_list["type"] ? "<th>Type</th>":]
					<th>Name</th>
					<th>Date</th>
					<th>Message</th>
				</thead>
				<tbody>"}
			while(qry.NextRow())
				var/row = qry.GetRowData()
				usr << "<tr>"
				if(!href_list["player"])
					usr << "<td><a href=\"?log=chat&player=[row["key"]]&type=[href_list["type"]]&p=[page]\">[row["key"]]</a></td>"
				if(!href_list["type"])
					usr << "<td><a href=\"?log=chat&player[href_list["player"]]&type=[row["m_type"]]&p=[page]\">[type2text(row["m_type"])]</a></td>"
				usr << "<td>[row["name"]]</td>\
				<td>[time2text(text2num(row["date"]) ,"DDD MMM DD")] [time2text(text2num(row["time"]), "hh:mm:ss")] [time2text(text2num(row["date"]), "YYYY")]</td>\
				<td>[ParseMessage(row["message"])]</td></tr>"
			usr << {"
				</tbody>
			</table>"}
		else
			usr << "No log file entries found. <a href=\"alog.dmb?log=chat\">Remove all filters.</a> <a href=\"alog.dmb\">To admin log.</a>"
	else
		var/sql = "SELECT `admin`,`body`,`date`,`time` FROM `c_admin_log`"
		if("admin" in href_list)
			sql += " WHERE `admin`=[handle.Quote(href_list["admin"])]"

		sql += " ORDER BY `id` DESC"

		var/page = 0
		if("p" in href_list) page = text2num(href_list["p"])
		page = round(page)
		if(page < 0) page = 0

		sql += " LIMIT [(page * 25)],25;"
		qry = handle.NewQuery()
		if(!qry.Execute(sql))
			usr << "<p>Failed to execute SQL query:<br />[sql]</p><p>[qry.ErrorMsg()]</p>"
			return

		if(qry && qry.RowCount())
			usr << "Page #[page+1]"
			if(href_list["admin"]) usr << " (filtering on [href_list["admin"]]'s actions)"
			usr << {" - <a href="?p=[page-1]&admin=[href_list["admin"]]">Prev</a> &middot; <a href="?p=[page+1]&admin=[href_list["admin"]]">Next</a>"}
			if(page || href_list["admin"]) usr << " &middot; <a href=\"alog.dmb\">Reset</a>"
			usr << " &middot; <a href=\"alog.dmb?log=chat\">Switch to chat log</a>"
			usr << {"<br />
			<table>
				<thead>
					<th>Administrator</th>
					<th>Date</th>
					<th>Action</th>
				</thead>
				<tbody>"}
			while(qry.NextRow())
				var/row = qry.GetRowData()
				usr << "<tr><td>"
				if(!("admin" in href_list))
					usr << "<a href=\"?admin=[row["admin"]]&p=[page]\">[row["admin"]]</a>"
				else usr << row["admin"]
				usr << "</td><td>[time2text(text2num(row["date"]) ,"DDD MMM DD")] [time2text(text2num(row["time"]), "hh:mm:ss")] [time2text(text2num(row["date"]), "YYYY")]</td><td>[row["body"]]</td></tr>"
			usr << {"
				</tbody>
			</table>"}
		else
			usr << "No log file entries found. <a href=\"alog.dmb\">Remove all filters.</a> <a href=\"alog.dmb?log=chat\">To chat log.</a>"
	usr << "</body></html>"